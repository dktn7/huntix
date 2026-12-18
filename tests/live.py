"""Exercise the cloud MCP bridge against a staged Huntix development build."""
import asyncio
import json
import os
import sys

from mcp import ClientSession, StdioServerParameters
from mcp.client.stdio import stdio_client


async def check():
    keys = ("PATH", "P", "LD_LIBRARY_PATH", "XDG_RUNTIME_DIR", "XDG_CACHE_HOME",
            "XDG_DATA_HOME", "XDG_CONFIG_HOME")
    server = StdioServerParameters(
        command=sys.executable,
        args=["/workspace/huntix-tools/bridge.py"],
        env={key: os.environ[key] for key in keys},
    )
    async with stdio_client(server) as streams, ClientSession(*streams) as client:
        await client.initialize()

        async def call(action, value=""):
            result = await client.call_tool("play", {"action": action, "value": value})
            assert not result.isError, result.content[0].text[:200]
            response = result.structuredContent or json.loads(result.content[0].text)
            assert response["ok"], response["message"]
            print(action, "PASS", flush=True)
            return response["data"]

        await call("start")
        try:
            assert "Dabik" in json.dumps(await call("tree"))
            await call("key", "Z")  # Leave the paused title before testing gameplay pause.
            await call("pause")
            stepped = await call("step", "3")
            assert stepped["frames"] == 3 and stepped["paused"]
            await call("resume")
            await call("key", "D")
            await call("right")
            await call("button", "a")
            assert "CityBreach" in json.dumps(await call("tree"))
        finally:
            await call("stop")


if __name__ == "__main__":
    asyncio.run(check())
