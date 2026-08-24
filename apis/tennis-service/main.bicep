targetScope = 'resourceGroup'

@description('Name of the existing API Management service in the target environment.')
param apimServiceName string

@description('Tennis Service backend URL in the target environment.')
param backendUrl string

module tennisService '../../infra/modules/apim-api.bicep' = {
  params: {
    apimServiceName: apimServiceName
    api: {
      name: 'tennis-service-api-01'
      displayName: 'Tennis Service API 01'
      path: 'tennis-svc-01'
      backendUrl: backendUrl
      openApiDefinition: loadTextContent('../../openapi/tennis-service.json')
      policy: loadTextContent('../../policies/rate-limit-policy.xml')
    }
  }
}

output apiId string = tennisService.outputs.apiId
output gatewayUrl string = tennisService.outputs.gatewayUrl
