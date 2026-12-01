import { createCloudFunction, createProbot } from "@probot/adapter-google-cloud-functions";
import app from "./app.js";

export const probotApp = createCloudFunction(app, { probot: createProbot() });
