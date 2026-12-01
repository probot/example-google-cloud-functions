# Probot & Google Cloud Functions example

This repository is an example of how to deploy the "Hello, World" of probot apps to [Google Cloud Functions (GCF)](https://cloud.google.com/functions).

## Local setup

Use Node.js 22. Install dependencies:

```
npm install
```

Start the Probot development server:

```
npm start
```

Follow the instructions to register a new GitHub app.

To run the same HTTP handler used in Google Cloud, set your [Probot environment variables](https://probot.github.io/docs/configuration/) and run:

```shell
npx functions-framework --target=probotApp
```

The function accepts signed GitHub webhook requests at `http://localhost:8080/`.

## Deployment

The app is continuously deployed to Google Cloud Functions on Node.js 22 using the [`setup-gcloud` GitHub Action](https://github.com/google-github-actions/setup-gcloud). The `probotApp` entry point uses `@probot/adapter-google-cloud-functions`, which brings in Probot 14 as a peer dependency. See [`.github/workflows/deploy.yml`](.github/workflows/deploy.yml) for the deployment workflow.

## License

[ISC](LICENSE)
