targetScope = 'resourceGroup'

@description('Configuration for an API imported into API Management.')
type apiConfiguration = {
  @description('Stable API resource identifier in API Management.')
  name: string

  @description('Display name shown in API Management.')
  displayName: string

  @description('Path appended to the API Management gateway URL.')
  path: string

  @description('Base URL of the backend service.')
  backendUrl: string

  @description('Complete OpenAPI JSON document.')
  openApiDefinition: string

  @description('Complete API policy XML document.')
  policy: string
}

@description('Name of the existing API Management service in the deployment resource group.')
param apimServiceName string

param api apiConfiguration

resource apim 'Microsoft.ApiManagement/service@2024-05-01' existing = {
  name: apimServiceName
}

resource apimApi 'Microsoft.ApiManagement/service/apis@2024-05-01' = {
  parent: apim
  name: api.name
  properties: {
    displayName: api.displayName
    format: 'openapi+json'
    path: api.path
    protocols: [
      'https'
    ]
    serviceUrl: api.backendUrl
    subscriptionRequired: true
    type: 'http'
    value: api.openApiDefinition
  }
}

resource apimApiPolicy 'Microsoft.ApiManagement/service/apis/policies@2024-05-01' = {
  parent: apimApi
  name: 'policy'
  properties: {
    format: 'rawxml'
    value: api.policy
  }
}

output apiId string = apimApi.id
output gatewayUrl string = '${apim.properties.gatewayUrl}/${api.path}'