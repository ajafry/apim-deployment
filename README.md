# API Management deployments

This project deploys source-controlled API contracts and policies to existing Azure API Management services. APIs are independently deployable and promoted in order through Development, Test, and Production.

The Product Service requires an APIM subscription key. Its API-level policy permits five requests per rolling 60-second window for each subscription and returns HTTP 429 when the limit is exceeded.

## Project structure

```text
.
|-- .github/workflows/deploy.yml
|-- apis/
|   `-- product-service/
|       |-- environments/
|       |   |-- dev.bicepparam
|       |   |-- prod.example.bicepparam
|       |   `-- test.example.bicepparam
|       `-- main.bicep
|-- infra/
|   `-- modules/
|       `-- apim-api.bicep
|-- openapi/
|   `-- product-service.json
`-- policies/
    `-- product-service.xml
```

`infra/modules/apim-api.bicep` contains the shared APIM resource implementation. Each directory under `apis/` is an independently deployable entry point that supplies its API identity, OpenAPI document, and policy.

Each API owns environment parameter files containing its target APIM name and backend URL. Bicep embeds the committed OpenAPI and XML files at compilation time, so the same contract and policy are promoted through every environment.

## Add another API

1. Add `openapi/<api-name>.json`.
2. Add `policies/<api-name>.xml`.
3. Copy `apis/product-service/main.bicep` to `apis/<api-name>/main.bicep`.
4. Update the API resource name, display name, path, and asset paths in the new wrapper.
5. Add `dev.bicepparam`, `test.bicepparam`, and `prod.bicepparam` under the new API's `environments/` directory.
6. Run the **Promote API** workflow and enter `<api-name>`.

The workflow validates that the input contains only lowercase letters, numbers, and hyphens and that the API entry point exists.

## GitHub environments

Create these GitHub Environments under **Settings > Environments**:

- `development`
- `test`
- `production`

Configure required reviewers on `test` and `production`. Leave `development` without reviewers so promotion starts there immediately.

Define the following secrets separately in each environment:

| Secret | Purpose |
| --- | --- |
| `AZURE_CLIENT_ID` | Client ID of the environment's workload identity |
| `AZURE_TENANT_ID` | Microsoft Entra tenant containing that identity |
| `AZURE_SUBSCRIPTION_ID` | Subscription containing the target APIM service |

Define this variable separately in each environment:

| Variable | Purpose |
| --- | --- |
| `AZURE_RESOURCE_GROUP` | Resource group containing the target APIM service |

The identity, tenant, subscription, and resource group can differ across all three environments. API-specific APIM names and backend URLs live in the API's environment parameter files.

The current target belongs in `development`:

| Setting | Development value |
| --- | --- |
| `AZURE_SUBSCRIPTION_ID` | `<development-subscription-id>` |
| `AZURE_RESOURCE_GROUP` | `<development-resource-group-name>` |

Set `AZURE_CLIENT_ID` and `AZURE_TENANT_ID` from the Development workload identity. Add Test and Production environment secrets and variables after those Azure environments are created.

For Product Service, `dev.bicepparam` contains the current Development APIM and backend values. When Test and Production are available, copy the corresponding `.example.bicepparam` files to `test.bicepparam` and `prod.bicepparam`, then replace their example values. The workflow deliberately refuses to start promotion until all three deployable parameter files exist.

## OIDC authentication

Create a federated credential for each environment's Azure identity. Its subject must match the repository and GitHub Environment:

```text
repo:<owner>/<repository>:environment:development
repo:<owner>/<repository>:environment:test
repo:<owner>/<repository>:environment:production
```

Grant each identity only the deployment permissions it needs, scoped to its APIM resource or APIM resource group. No Azure client secret is stored in GitHub.

## Promotion workflow

Run **Actions > Promote API > Run workflow**, enter the API directory name such as `product-service`, and select the last environment in the promotion.

The jobs run sequentially:

```text
Validate Bicep
  -> Preview and deploy Development
  -> Approve, preview, and deploy Test
  -> Approve, preview, and deploy Production
```

A failed validation, preview, or deployment stops later environments. GitHub records the approvals and deployment history for each environment. The exact Git commit selected when the workflow starts is used throughout the promotion.

Selecting `development` deploys only Development. Selecting `test` deploys Development and then Test. Selecting `production` runs the complete Development to Test to Production sequence. This allows Development deployments before the later APIM environments exist.

Deployment success is currently the only automated promotion check. Add environment-specific smoke or integration tests after each deployment before using this workflow for production traffic.

## Local Development deployment

The checked-in Development parameters contain the current APIM name and backend URL. The subscription and resource group remain deployment-scope concerns:

```powershell
az account set --subscription <development-subscription-id>

az deployment group what-if `
  --resource-group <development-resource-group-name> `
  --template-file apis/product-service/main.bicep `
  --parameters apis/product-service/environments/dev.bicepparam

az deployment group create `
  --name product-service-dev `
  --resource-group <development-resource-group-name> `
  --template-file apis/product-service/main.bicep `
  --parameters apis/product-service/environments/dev.bicepparam
```

## Contract updates

Regenerate `openapi/product-service.json` from the application, review the diff, and commit it with the application change. Redeployment synchronizes the APIM API to the complete document: matching operations are updated, new operations are added, and operations absent from the document are removed.

Every operation should have a stable, unique `operationId`. The current Product Service document does not provide operation IDs, so update the application's OpenAPI generator before relying on operation-level policies.

The rate-limit counter is based on the APIM subscription identity, not the raw key value. Primary and secondary keys for the same subscription share one quota.