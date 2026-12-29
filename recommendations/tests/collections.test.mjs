import assert from "node:assert/strict";
import {readFileSync} from "node:fs";
import test from "node:test";
import {collectionView, searchable, selectBooks, rate, views} from "../../server/app/static/discover/collections.js";
import {LANGUAGES, chooseGuideLanguage, interfaceLanguage, message} from "../../server/app/static/discover/i18n.js";

const fromSite = name => JSON.parse(readFileSync(new URL("../../server/app/static/discover/data/"+name+".json", import.meta.url)));
const books = fromSite("books").map(b => ({...b, search: searchable(b)}));
const catalog = {books, meta:fromSite("catalog"), guides:fromSite("guides"), co:fromSite("co-index")};
const empty={seen:[],marks:{}};
const select=(v,params={},profile=empty) =>
  selectBooks(catalog,v,new URLSearchParams(params),profile);

test("distinct recommenders, total readers and the quarterly selection stay distinct", () => {
  const recommended=select("recommended"), mentioned=select("top");
  assert.ok(recommended.every((b,i)=>i===0 || b.recommendations<=recommended[i-1].recommendations));
  assert.ok(mentioned.every((b,i)=>i===0 || b.readers<=mentioned[i-1].readers));
  assert.notDeepEqual(recommended.slice(0,8),mentioned.slice(0,8));
  const quarterly = {
    ...catalog,
    books: [
      books[0],
      { ...books[1], periodCount: 0 },
      { ...books[2], periodCount: 2 },
      { ...books[890], periodCount: 4 },
      { ...books[400], periodCount: 2 },
    ],
  };
  for (const view of ["quarterly", "annual"]) {
    const selected = params => selectBooks(quarterly, view, new URLSearchParams(params), empty);
    assert.deepEqual(selected({sort:"recommended"}).map(b => b.id), [books[890].id, books[2].id, books[400].id]);
    assert.deepEqual(selected({min:3}).map(b => b.id), [books[890].id]);
  }
});
test("title, author, abbreviation and romanized title find the same work", () => {
  for(const q of ["sicp","计算机程序的构造和解释","jsjcxdgzhjs","Abelson Structure"]) {
    assert.ok(select("search",{q}).some(b=>b.id==="OL3267304W"),q);
  }
  assert.ok(select("search",{q:"zyxwv999"}).length===0);
});
test("combined filters and actual guide availability restrict the whole index", () => {
  const rows=select("explore",{topic:"programming",min:"50",rate:"45",from:"1970",until:"2010",score:"50"});
  assert.ok(rows.length>0);
  assert.ok(rows.every(b=>b.topics.includes("programming")&&b.recommendations>=50&&rate(b)>=.45&&b.year>=1970&&b.year<=2010&&b.score>=50));
  const ready=select("ready").map(b=>b.id);
  assert.deepEqual(new Set(ready),new Set(Object.keys(catalog.guides)));
});
test("shelf, shared lists and co-mention recommendations use the user's chosen works", () => {
  const profile={seen:["OL88800W"],marks:{OL3267304W:{status:"read",rating:5},OL88800W:{status:"want",rating:0}}};
  assert.deepEqual(select("shelf",{status:"read"},profile).map(b=>b.id),["OL3267304W"]);
  assert.deepEqual(select("shared",{ids:"OL88800W"}).map(b=>b.id),["OL88800W"]);
  const recommended=select("personal",{},profile);
  assert.ok(recommended.length>0);
  assert.ok(recommended.every(b=>!profile.marks[b.id]&&!profile.seen.includes(b.id)));
});

test("all interface languages translate the same controls, topics and placeholders", () => {
  const load = code => JSON.parse(readFileSync(new URL(`../../server/app/static/discover/locales/${code}.json`, import.meta.url)));
  const primary = load("zh-Hans");
  const placeholders = value => [...value.matchAll(/\{[a-z]+\}/g)].map(match => match[0]).sort();
  const code = readFileSync(new URL("../../server/app/static/discover/shelf.js", import.meta.url), "utf8");
  for (const [, key] of code.matchAll(/\b(?:t|msg)\("([a-z][\w.-]+)"\s*[,)]/g)) assert.ok(primary[key], key);
  for (const view of views) assert.ok(primary[`view.${view}`]);
  for (const language of Object.keys(LANGUAGES)) {
    const copy = load(language);
    assert.deepEqual(Object.keys(copy).sort(), Object.keys(primary).sort());
    for (const key of Object.keys(copy)) assert.deepEqual(placeholders(copy[key]), placeholders(primary[key]), key);
    for (const topic of catalog.meta.topics) assert.ok(copy[`topic.${topic.slug}`]);
  }
  assert.equal(message(load("en"), "publication", {year: 1996}), "First published 1996");
});

test("explicit interface and edition preferences take precedence independently", () => {
  assert.equal(interfaceLanguage("ja", "hi"), "ja");
  assert.equal(interfaceLanguage("zh-Hans-TW", "zh-Hant"), "zh-Hans");
  assert.equal(interfaceLanguage("zh-Hant", "zh-Hans"), "zh-Hant");
  assert.equal(interfaceLanguage(null, null, "zh_HK"), "zh-Hant");
  assert.equal(interfaceLanguage(null, "zh-Hans", "zh-TW"), "zh-Hans");
  assert.equal(interfaceLanguage("unknown", "ko"), "ko");
  assert.equal(interfaceLanguage(null, null), "zh-Hans");
  const editions = catalog.guides.OL3267304W;
  assert.equal(chooseGuideLanguage(editions, null, "hi"), "hi");
  assert.equal(chooseGuideLanguage(editions, null, "zh-Hant"), "zh-Hant");
  assert.equal(chooseGuideLanguage(editions, "zh-Hans", "zh-Hant"), "zh-Hans");
  assert.equal(chooseGuideLanguage(editions, "zh-TW", "en"), "zh-Hant");
  assert.equal(chooseGuideLanguage(editions, "ja", "en"), "ja");
  assert.equal(chooseGuideLanguage({en: editions.en}, null, "ja"), "en");
});

test("canonical hubs open the full filtered catalog while explicit views retain their scope", () => {
  for (const key of ["author", "topic"]) {
    const value = books[0][key === "author" ? "authors" : "topics"][0];
    const params = new URLSearchParams({ui: "en", [key]: value});
    assert.equal(collectionView(params), key);
    params.set("view", "explore");
    assert.equal(collectionView(params), "explore");
  }
  assert.equal(collectionView(new URLSearchParams("ui=en")), "quarterly");
});
