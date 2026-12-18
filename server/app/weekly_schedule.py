"""Run the HN importer outside the web request process."""
import asyncio
from contextlib import asynccontextmanager, suppress
import logging
import os
from pathlib import Path
import sys


async def update_loop():
    while True:
        try:
            process = await asyncio.create_subprocess_exec(
                sys.executable, str(Path(__file__).with_name("weekly.py"))
            )
            try:
                if await process.wait():
                    logging.error("HN update failed, retaining previous weekly ranking")
            finally:
                if process.returncode is None:
                    process.terminate()
                    await process.wait()
        except OSError:
            logging.exception("Could not run HN updater")
        # The importer skips fresh snapshots. Retry failed imports in five minutes.
        await asyncio.sleep(300)


@asynccontextmanager
async def weekly_lifespan(app):
    if os.getenv("ISLA_WEEKLY_UPDATES", "true").lower() in {"0", "false", "no", "off"}:
        yield
        return
    task = asyncio.create_task(update_loop())
    try:
        yield
    finally:
        task.cancel()
        with suppress(asyncio.CancelledError):
            await task
