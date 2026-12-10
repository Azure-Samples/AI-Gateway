---
name: Floo MCP
architectureDiagram: images/model-context-protocol.gif
categories:
  - AI Agents
  - Knowledge & Tools
services:
  - MCP
shortDescription: Front the remote Floo MCP server through Azure API Management.
detailedDescription: Learn to front a hosted remote Model Context Protocol (MCP) server through Azure API Management. This lab exposes the Floo MCP server, which gives agents 40 tools to build and run production web apps (hosting, Postgres, auth, scheduled jobs and storage), through an APIM gateway so calls gain subscription management, logging and a single controlled entry point, with the Floo API key kept in a secret APIM named value instead of client code.
tags: []
authors:
  - patrick-donohoe
---

# APIM ❤️ AI Agents

## [Floo MCP lab](floo-mcp.ipynb)

Playground to experiment the [Model Context Protocol](https://modelcontextprotocol.io/) with Azure API Management to enable plug & play of tools to LLMs, fronting a hosted remote MCP server instead of a self-hosted one.

[Floo](https://getfloo.com/docs/guides/mcp) lets you build and run production web apps with your agent: hosting, Postgres, auth, scheduled jobs and storage, managed through MCP. Its MCP server is remote (Streamable HTTP) at `https://api.getfloo.com/mcp` and authenticates with OAuth or an `Authorization: Bearer` header carrying your Floo API key (the `FLOO_KEY` environment variable).

This lab deploys Azure API Management, registers the Floo MCP server as a streamable MCP API in APIM backed by `https://api.getfloo.com/mcp`, and stores the Floo API key in a secret APIM named value that the backend injects as the `Authorization` header, so MCP clients call the APIM gateway URL (`<gateway>/floo/mcp`) without ever handling the Floo key directly.

### Prerequisites

- [Python 3.12 or later version](https://www.python.org/) installed
- [VS Code](https://code.visualstudio.com/) installed with the [Jupyter notebook extension](https://marketplace.visualstudio.com/items?itemName=ms-toolsai.jupyter) enabled
- [uv](https://docs.astral.sh/uv/) — run `uv sync` from the repo root to install dependencies
- [An Azure Subscription](https://azure.microsoft.com/free/) with [Contributor](https://learn.microsoft.com/en-us/azure/role-based-access-control/built-in-roles/privileged#contributor) + [RBAC Administrator](https://learn.microsoft.com/en-us/azure/role-based-access-control/built-in-roles/privileged#role-based-access-control-administrator) or [Owner](https://learn.microsoft.com/en-us/azure/role-based-access-control/built-in-roles/privileged#owner) roles
- [Azure CLI](https://learn.microsoft.com/cli/azure/install-azure-cli) installed and [Signed into your Azure subscription](https://learn.microsoft.com/cli/azure/authenticate-azure-cli-interactively)
- A Floo account and API key, provided to the notebook as the `FLOO_KEY` environment variable

### 🚀 Get started

Proceed by opening the [Jupyter notebook](floo-mcp.ipynb), and follow the steps provided.

### 🗑️ Clean up resources

When you're finished with the lab, you should remove all your deployed resources from Azure to avoid extra charges and keep your Azure subscription uncluttered.
Delete the lab resource group, for example with `az group delete --name lab-floo-mcp --yes`.
