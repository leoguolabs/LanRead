import json

import httpx
import pytest

from app import weekly

END = 1_800_000_000
BOOKS = {
    "OL1W": {"id": "OL1W", "title": "The Buried Giant", "authors": ["Kazuo Ishiguro"]},
    "OL2W": {"id": "OL2W", "title": "The Remains of the Day", "authors": ["Kazuo Ishiguro"]},
}
TITLES = weekly.title_index(BOOKS)


def comment(identifier, author, time, text="I recommend The Buried Giant"):
    return {"type": "comment", "by": author, "id": identifier, "time": time, "text": text}


def test_window_unique_accounts_and_tie_order():
    items = [
        comment(1, "alice", END - weekly.WEEK),
        comment(2, "alice", END - 8),
        comment(3, "bob", END - 7),
        comment(4, "eve", END - weekly.WEEK - 1),
        comment(5, "eve", END),
        comment(6, "eve", END - 6, "I recommend The Remains of the Day"),
        dict(comment(7, "mallory", END - 2), deleted=True),
        dict(comment(8, "mallory", END - 1), dead=True),
    ]
    result = weekly.ranking(items, BOOKS, TITLES, END)
    assert result["commentIDs"] == [1, 2, 3, 6]
    assert [b["weeklyCount"] for b in result["books"]] == [2, 1]
    rows = result["commentsByBook"]["OL1W"]
    assert [row[0] for row in rows] == [3, 2, 1]
    assert result["commentsByBook"]["OL2W"][0][0] == 6
    tied = weekly.ranking(items[2:], BOOKS, TITLES, END)
    assert [b["id"] for b in tied["books"]] == ["OL2W", "OL1W"]


def test_weekly_comments_keep_one_plain_text_copy_per_book_and_hn_id():
    text = "I recommend <i>The Buried Giant</i> by Kazuo Ishiguro.<p>I recommend The Buried Giant &amp; more."
    item = comment(9, "alice", END - 1, text)
    result = weekly.ranking([item, item], BOOKS, TITLES, END)
    assert result["commentsByBook"] == {
        "OL1W": [[9, "alice", "2027-01-15",
                  "I recommend The Buried Giant by Kazuo Ishiguro.\nI recommend The Buried Giant & more."]]
    }


def test_exclude_mentions_criticism_questions_and_comparisons():
    for text in ("I read The Buried Giant", "I do not recommend The Buried Giant",
                 "Do you recommend The Buried Giant?", "&gt; I recommend The Buried Giant"):
        assert not list(weekly.recommended_works(text, TITLES, BOOKS))
    text = "If you like The Remains of the Day, I recommend The Buried Giant by Kazuo Ishiguro."
    assert list(weekly.recommended_works(text, TITLES, BOOKS)) == ["OL1W"]


def test_incremental_refresh_rechecks_old_comments_and_preserves_last_good_file(tmp_path):
    end = END + 18000
    path = tmp_path / "weekly.json"
    path.write_text(json.dumps({"asOf": end-3600, "commentIDs": [1], "books": []}))
    (tmp_path / "books.json").write_text(json.dumps(list(BOOKS.values())))

    def respond(request):
        if request.url.host == "hn.algolia.com":
            start = int(request.url.params["numericFilters"].split(",")[0].split("=")[1])
            hit = {"objectID": "2", "created_at_i": start, "comment_text": "I recommend The Buried Giant"}
            return httpx.Response(200, json={"hits": [hit], "nbHits": 1, "nbPages": 1})
        if request.url.path.endswith("1.json"):
            return httpx.Response(200, json={"id": 1, "deleted": True})
        return httpx.Response(200, json=comment(2, "alice", end-10))

    with httpx.Client(transport=httpx.MockTransport(respond)) as client:
        weekly.refresh(client, end, tmp_path)
    saved = path.read_bytes()
    assert json.loads(saved)["commentIDs"] == [2]
    with httpx.Client(transport=httpx.MockTransport(lambda request: httpx.Response(200, json={}))) as client:
        with pytest.raises(KeyError):
            weekly.refresh(client, end + 3600, tmp_path)
    assert path.read_bytes() == saved


def test_search_splits_capped_results_without_skipping_boundary():
    def respond(request):
        bounds = request.url.params["numericFilters"]
        if bounds == "created_at_i>=10,created_at_i<12":
            return httpx.Response(200, json={"hits": [], "nbHits": 2000, "nbPages": 2})
        assert bounds in ("created_at_i>=10,created_at_i<11", "created_at_i>=11,created_at_i<12")
        stamp = 10 if bounds.endswith("<11") else 11
        return httpx.Response(200, json={"hits": [{"created_at_i": stamp}], "nbHits": 1, "nbPages": 1})

    with httpx.Client(transport=httpx.MockTransport(respond)) as client:
        assert [hit["created_at_i"] for hit in weekly.comments(client, 10, 12)] == [10, 11]


def test_weekly_endpoint_prefers_runtime_snapshot_and_falls_back_to_bundle(tmp_path, monkeypatch):
    from starlette.testclient import TestClient
    from app import discovery

    output = tmp_path / "weekly.json"
    monkeypatch.setattr(discovery, "WEEKLY_OUTPUT", output)
    client = TestClient(discovery.site)
    assert client.get("/data/weekly.json").json() == json.loads((weekly.DATA / "weekly.json").read_bytes())
    output.write_text(json.dumps({"asOf": END, "books": []}))
    response = client.get("/data/weekly.json")
    assert response.json()["asOf"] == END
    assert response.headers["cache-control"] == "no-cache"


def test_rolling_lists_deduplicate_across_weeks_and_expire_independently(tmp_path):
    day = 86400
    rows = [
        ["OL1W", 1, "alice", END - 365 * day, ""],
        ["OL1W", 2, "bob", END - 90 * day, ""],
        ["OL1W", 3, "bob", END - 1, ""],
        ["OL2W", 4, "eve", END - 90 * day - 1, ""],
        ["OL2W", 5, "max", END - 365 * day - 1, ""],
        ["OL2W", 6, "sam", END, ""],
    ]
    weekly.publish_periods(tmp_path, rows, BOOKS, END)
    lists = json.loads((tmp_path / "rankings.json").read_bytes())
    assert [b["periodCount"] for b in lists["quarterly"]["books"]] == [1]
    assert [b["periodCount"] for b in lists["annual"]["books"]] == [2, 1]
    assert [row[0] for row in lists["quarterly"]["commentsByBook"]["OL1W"]] == [3, 2]
    history = json.loads((tmp_path / "ranking-history.json").read_bytes())
    assert history["rows"] == rows[:4]
