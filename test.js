import { createHmac } from "node:crypto";
import { suite } from "uvu";
import * as assert from "uvu/assert";
import nock from "nock";
import {
  createCloudFunction,
  Probot,
  ProbotOctokit,
} from "@probot/adapter-google-cloud-functions";

import app from "./app.js";

nock.disableNetConnect();

const test = suite("app");
test("comments on a signed issues.opened webhook", async () => {
  const secret = "test-webhook-secret";
  const probot = new Probot({
    // simple authentication as alternative to appId/privateKey
    githubToken: "test",
    secret,
    // disable logs
    logLevel: "warn",
    // disable request throttling and retries
    Octokit: ProbotOctokit.defaults({
      throttle: { enabled: false },
      retry: { enabled: false },
    }),
  });
  const handler = createCloudFunction(app, { probot });

  const mock = nock("https://api.github.com")
    .post(
      "/repos/probot/example-google-cloud-function/issues/1/comments",
      (requestBody) => {
        assert.equal(requestBody, { body: "Hello, World!" });

        return true;
      }
    )
    .reply(201, {});

  const rawBody = Buffer.from(JSON.stringify({
    action: "opened",
    repository: {
      owner: {
        login: "probot",
      },
      name: "example-google-cloud-function",
    },
    issue: {
      number: 1,
    },
  }));
  const signature = createHmac("sha256", secret).update(rawBody).digest("hex");
  const headers = new Map([
    ["x-github-delivery", "1"],
    ["x-github-event", "issues"],
    ["x-hub-signature-256", `sha256=${signature}`],
  ]);
  let response;
  await handler(
    { rawBody, get: (name) => headers.get(name) },
    {
      status: (status) => ({
        send: (body) => {
          response = { status, body };
        },
      }),
    }
  );

  assert.equal(response, { status: 200, body: { ok: true } });
  assert.equal(mock.activeMocks(), []);
});

test.run();
