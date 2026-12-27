// Runs every command of an installed `summate` against a pretend Summate on this
// computer, signing in and out included. No account, nothing leaves the machine.
//
//   node smoke.mjs summate            bun smoke.mjs bunx --bun summate
import assert from "node:assert/strict";
import { spawn } from "node:child_process";
import fs from "node:fs";
import http from "node:http";
import os from "node:os";
import path from "node:path";

const [command, ...before] = process.argv.slice(2);
if (!command) throw new Error("Pass the command to test.");

const url = "https://example.com/";
const brief = {
  id: 7,
  name: "Morning AI",
  status: "active",
  schedule: {
    cadence: "daily",
    times: ["07:00"],
    weekdays: [],
    timezone: "UTC",
  },
  next_edition_at: null,
  instructions: "",
  follows_all_newsletters: false,
  sources: [{ id: "s1", name: "Example", problem: null }],
  url,
};
const changed = { brief, source_problems: [], finish_url: null };
const ANSWERS = {
  find_sources: {
    sources: [{ name: "Example", kind: "blog", url, posts_per_month: 1 }],
  },
  preview_brief: {
    since_days: 7,
    sources: [
      {
        url,
        name: "Example",
        problem: null,
        items: [{ title: "A post", url, date: null }],
      },
    ],
  },
  summarize_video: {
    status: "ready",
    title: "A video",
    summary: "Short.",
    points: [],
    page: url,
  },
  list_briefs: { briefs: [brief] },
  read_brief: {
    edition: {
      id: 1,
      name: "Morning AI",
      status: "ready",
      sent_at: "2026-01-01T07:00:00Z",
      url,
      stories: [
        {
          title: "A story",
          source: "Example",
          url,
          summary: "Short.",
          takeaways: [],
        },
      ],
    },
  },
  create_brief: changed,
  update_brief: changed,
};
const OPEN = ["find_sources", "preview_brief", "summarize_video"];

const server = http.createServer(async (req, res) => {
  let body = "";
  for await (const chunk of req) body += chunk;
  const reply = (status, json) =>
    res
      .writeHead(status, { "content-type": "application/json" })
      .end(JSON.stringify(json));
  if (req.url === "/oauth/register") return reply(201, { client_id: "c" });
  if (req.url === "/oauth/token")
    return reply(200, {
      access_token: "good",
      refresh_token: "r",
      expires_in: 3600,
    });
  if (req.url === "/oauth/revoke") return reply(200, {});
  if (req.url !== "/mcp") return reply(404, {});
  const { name } = JSON.parse(body).params;
  const auth = req.headers.authorization;
  if (auth !== (OPEN.includes(name) ? undefined : "Bearer good"))
    return reply(401, {});
  reply(200, { result: { structuredContent: ANSWERS[name] } });
});
await new Promise((resolve) => server.listen(0, "127.0.0.1", resolve));
const origin = `http://127.0.0.1:${server.address().port}`;

const home = fs.mkdtempSync(path.join(os.tmpdir(), "summate-smoke-"));
const env = {
  ...process.env,
  XDG_CONFIG_HOME: home,
  SUMMATE_URL: origin,
  NO_COLOR: "1",
};
if (process.platform !== "win32") {
  // So that signing in opens no real browser.
  const bin = path.join(home, "bin");
  fs.mkdirSync(bin);
  for (const name of ["open", "xdg-open"])
    fs.writeFileSync(path.join(bin, name), "#!/bin/sh\n", { mode: 0o755 });
  env.PATH = `${bin}${path.delimiter}${process.env.PATH}`;
}

function summate(args, onError = () => {}) {
  return new Promise((resolve, reject) => {
    const child = spawn(command, [...before, ...args], {
      env,
      stdio: ["ignore", "pipe", "pipe"],
    });
    const timer = setTimeout(() => {
      child.kill();
      reject(new Error(`summate ${args.join(" ")} never ended`));
    }, 60_000);
    let out = "";
    let err = "";
    child.stdout.on("data", (d) => (out += d));
    child.stderr.on("data", (d) => {
      err += d;
      onError(err);
    });
    child.on("error", reject);
    child.on("close", (code) => {
      clearTimeout(timer);
      resolve({ code, out, err });
    });
  });
}

async function check(args, code, pattern) {
  const got = await summate(args);
  const said = `${got.out}${got.err}`;
  assert.equal(got.code, code, `summate ${args.join(" ")}: ${said}`);
  assert.match(said, pattern);
  console.log(`ok  summate ${args.join(" ")}`);
  return got;
}

try {
  const version = process.env.EXPECT_VERSION;
  await check(
    ["--version"],
    0,
    version
      ? new RegExp(`^${version.replaceAll(".", "\\.")}\\s*$`)
      : /^\d+\.\d+\.\d+\s*$/,
  );
  await check(["--help"], 0, /summate start/);
  await check(["nope"], 2, /no command called/);
  await check(["find", "AI safety"], 0, /Example/);
  const { out } = await check(["find", "AI", "--json"], 0, /"sources"/);
  assert.equal(JSON.parse(out).sources.length, 1);
  await check(["preview", url], 0, /A post/);
  await check(["video", url], 0, /A video/);
  await check(["start"], 2, /needs a terminal/);
  await check(["list"], 4, /summate login/);

  // Signing in, with this script as the browser.
  let landed;
  const { code, err } = await summate(["login"], (text) => {
    const link = text.match(/^http\S+\/connect\/agent\?\S+(?=\n)/m)?.[0];
    if (!link || landed) return;
    const asked = new URL(link).searchParams;
    const answer = new URLSearchParams({
      state: asked.get("state"),
      iss: origin,
      code: "k",
    });
    landed = fetch(`${asked.get("redirect_uri")}?${answer}`, {
      redirect: "manual",
    });
  });
  assert.equal(code, 0, err);
  assert.equal(
    (await landed).headers.get("location"),
    `${origin}/terminal/connected`,
  );
  console.log("ok  summate login");

  await check(["list"], 0, /Morning AI/);
  await check(["read"], 0, /A story/);
  await check(["plan"], 0, /Nothing is waiting/);
  const when = ["--every", "day", "--at", "7"];
  await check(["create", "AI", "--source", url, ...when], 0, /Morning AI/);
  await check(["update", "7", "--name", "New"], 0, /Morning AI/);
  await check(["pause", "7"], 0, /Morning AI/);
  await check(["resume", "7"], 0, /Morning AI/);
  await check(["logout"], 0, /Signed out/);
  await check(["list"], 4, /summate login/);
  console.log("Everything works.");
} finally {
  server.close();
  server.closeAllConnections();
  fs.rmSync(home, { recursive: true, force: true });
}
