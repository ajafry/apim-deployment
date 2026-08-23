targetScope = 'resourceGroup'

@description('Name of the existing API Management service in the target environment.')
param apimServiceName string

@description('Product Service backend URL in the target environment.')
param backendUrl string

module productService '../../infra/modules/apim-api.bicep' = {
  params: {
    apimServiceName: apimServiceName
    api: {
      name: 'product-service-api-01'
      displayName: 'Product Service API 01'
      path: 'product-svc-01'
      backendUrl: backendUrl
      openApiDefinition: loadTextContent('../../openapi/product-service.json')
      policy: loadTextContent('../../policies/product-service.xml')
    }
  }
}

output apiId string = productService.outputs.apiId
output gatewayUrl string = productService.outputs.gatewayUrl