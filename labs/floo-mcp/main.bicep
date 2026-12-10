// ------------------
//    PARAMETERS
// ------------------

param apimSku string
param apimSubscriptionsConfig array = []

@secure()
param flooApiKey string
param flooPath string = 'floo'
param flooMcpUrl string = 'https://api.getfloo.com/mcp'

// ------------------
//    VARIABLES
// ------------------

var resourceSuffix = uniqueString(subscription().id, resourceGroup().id)
var policyXml = loadTextContent('policy.xml')
var logSettings = {
  headers: [ 'Content-type', 'User-agent' ]
  body: { bytes: 8192 }
}

// ------------------
//    RESOURCES
// ------------------

// 1. Log Analytics Workspace
module lawModule '../../modules/operational-insights/v1/workspaces.bicep' = {
  name: 'lawModule'
}

// 2. Application Insights
module appInsightsModule '../../modules/monitor/v1/appinsights.bicep' = {
  name: 'appInsightsModule'
  params: {
    lawId: lawModule.outputs.id
    customMetricsOptedInType: 'WithDimensions'
  }
}

// 3. API Management
module apimModule '../../modules/apim/v2/apim.bicep' = {
  name: 'apimModule'
  params: {
    apimSku: apimSku
    apimSubscriptionsConfig: apimSubscriptionsConfig
    lawId: lawModule.outputs.id
    appInsightsId: appInsightsModule.outputs.id
    appInsightsInstrumentationKey: appInsightsModule.outputs.instrumentationKey
  }
}

resource apimService 'Microsoft.ApiManagement/service@2024-06-01-preview' existing = {
  name: 'apim-${resourceSuffix}'
  dependsOn: [
    lawModule
    apimModule
  ]
}

// Floo API key, stored as a secret named value and injected by the backend
// as the Authorization header, following the gemini-mcp-agents lab pattern.
resource namedValueFlooApiKey 'Microsoft.ApiManagement/service/namedValues@2024-06-01-preview' = {
  name: 'floo-api-key'
  parent: apimService
  properties: {
    displayName: 'Floo-API-Key'
    value: 'Bearer ${flooApiKey}'
    secret: true
    tags: [
      'floo'
    ]
  }
  dependsOn: [
    apimService
  ]
}

// https://learn.microsoft.com/azure/templates/microsoft.apimanagement/service/backends
resource backendFloo 'Microsoft.ApiManagement/service/backends@2024-06-01-preview' = {
  name: 'floo-backend'
  parent: apimService
  properties: {
    description: 'Backend for the remote Floo MCP server'
    url: flooMcpUrl
    protocol: 'http'
    credentials: {
      header: {
        Authorization: ['{{floo-api-key}}']
      }
    }
  }
  dependsOn: [
    namedValueFlooApiKey
    apimService
  ]
}

// The Floo MCP server, exposed through APIM as a streamable MCP API,
// following the modules/apim-streamable-mcp shape.
resource flooMCP 'Microsoft.ApiManagement/service/apis@2024-06-01-preview' = {
  name: 'floo-mcp-server'
  parent: apimService
  properties: {
    displayName: 'Floo MCP Server'
    description: 'Floo - build and run production web apps with your agent: hosting, Postgres, auth, scheduled jobs and storage, managed through MCP.'
    type: 'mcp'
    subscriptionRequired: false
    backendId: backendFloo.name
    path: '${flooPath}/mcp'
    protocols: [
      'https'
    ]
    mcpProperties: {
      transportType: 'streamable'
    }
    authenticationSettings: {
      oAuth2AuthenticationSettings: []
      openidAuthenticationSettings: []
    }
    subscriptionKeyParameterNames: {
      header: 'api-key'
      query: 'subscription-key'
    }
    isCurrent: true
  }
  dependsOn: [
    backendFloo
  ]
}

// https://learn.microsoft.com/azure/templates/microsoft.apimanagement/service/apis/policies
resource flooAPIPolicy 'Microsoft.ApiManagement/service/apis/policies@2024-06-01-preview' = {
  name: 'policy'
  parent: flooMCP
  properties: {
    format: 'rawxml'
    value: policyXml
  }
  dependsOn: [
    backendFloo
  ]
}

resource apiDiagnostics 'Microsoft.ApiManagement/service/apis/diagnostics@2022-08-01' = {
  name: 'applicationinsights'
  parent: flooMCP
  properties: {
    alwaysLog: 'allErrors'
    httpCorrelationProtocol: 'W3C'
    logClientIp: true
    loggerId: resourceId(resourceGroup().name, 'Microsoft.ApiManagement/service/loggers', apimService.name, 'appinsights-logger')
    metrics: true
    verbosity: 'verbose'
    sampling: {
      samplingType: 'fixed'
      percentage: 100
    }
    frontend: {
      request: logSettings
      response: logSettings
    }
    backend: {
      request: logSettings
      response: logSettings
    }
  }
}

// ------------------
//    OUTPUTS
// ------------------

output applicationInsightsAppId string = appInsightsModule.outputs.appId
output applicationInsightsName string = appInsightsModule.outputs.applicationInsightsName

output logAnalyticsWorkspaceId string = lawModule.outputs.customerId
output apimServiceId string = apimModule.outputs.id
output apimResourceName string = apimService.name
output apimResourceGatewayURL string = apimModule.outputs.gatewayUrl
output flooMCPGatewayURL string = '${apimModule.outputs.gatewayUrl}/${flooPath}/mcp'

output apimSubscriptions array = apimModule.outputs.apimSubscriptions
