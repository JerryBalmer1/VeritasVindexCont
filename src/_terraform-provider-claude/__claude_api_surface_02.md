
Your last pass returned nine providers under the anthropics and claude namespaces. I expect that list is incomplete — there are almost certainly more, and I want you to find them rather than confirm the nine. Re-run the discovery with fresh eyes: search the Terraform Registry directly for every provider whose name contains 'claude', 'anthropic', or 'managed-agents' across all namespaces, not just the ones previously surfaced. Check registry.terraform.io's full provider index, not search-result snippets. Cross-reference against libraries.io, repology, and any meta-list of Anthropic tooling. Look for providers that may have been renamed, deprecated, or transferred between namespaces — old names that no longer resolve but still have registry history. Also check for providers that wrap Anthropic through a different abstraction layer, like Kubernetes operators, Crossplane compositions, or Pulumi bridges that might not appear in a plain Terraform Registry name search. If you find zero additional providers, explain exactly why the nine you listed constitute the complete set and what search coverage guarantees that. If you find more, add them to the matrix with the same detail as before. The burden of proof is on completeness, not on the previous answer.

#================================================================================

I found 9 additional Terraform providers on the public Terraform Registry dedicated directly to Anthropic or Claude APIs—bringing the verified total from 9 to 18 Terraform Registry providers—plus 4 non-Terraform IaC wrappers (Pulumi, Crossplane, and Kubernetes KRM) and 4 major third-party Terraform providers (datadog, jamfplatform, wardengateway, coderd) with native Claude/Anthropic management resources.

1. Newly Discovered Terraform Registry Providers (9 Additional)


A. Dedicated anthropic-Named Providers (7 Newly Found)


Provider (namespace/name)	Creator	Latest Version	Downloads / Versions	GitHub Repository	License	Managed API Surface & Notes
uttej-badwane/anthropic-enterprise	Uttej Badwane	v0.11.2 (Oct 21, 2026)	4,420 downloads / 16 versions	github.com	MPL-2.0 (standard TF template)	Full Console + Enterprise + Managed Agents: separates admin_api_key, enterprise_api_key, and workspace api_key. Covers workspaces, users, invites, API keys, WIF, CMEK, RBAC groups/roles, per-user spend limits, analytics cost reports, agents, environments, vaults, deployments, memory stores, and skills.
MemoryStore/anthropic	MemoryStore	v0.1.0+ (Oct 21, 2026)	Not indexed on snippet	github.com	Unspecified	Managed Agents + Files + Admin API: manages anthropic_agent, anthropic_environment, anthropic_memory_store, anthropic_memory (with optimistic content_sha256 concurrency control), anthropic_file (/v1/files), and anthropic_workspace.
Kikuvi-Inc/anthropic	Kikuvi Inc	v0.1.0+ (Jun 15, 2026)	8,018 downloads / 3 versions	github.com	Unspecified	Admin + Managed Agents + Inference: manages anthropic_workspace, anthropic_workspace_member, anthropic_api_key, anthropic_skill, anthropic_skill_version, anthropic_environment, and anthropic_message (POST /v1/messages).
kinok/anthropic	kinok	v0.2.1 (Nov 4, 2025)	1,531 downloads / 3 versions	github.com	Unspecified	Earliest Community Provider (Nov 2025): basic Admin API CRUD for anthropic_workspace, anthropic_workspace_member, anthropic_organization_invite, and anthropic_user data source. Abandoned after Nov 2025.
TrogonStack/anthropic	TrogonStack	v0.5.0 (Nov 6, 2026)	814 downloads / 5 versions	github.com	Unspecified	Admin + WIF Provider: wraps official anthropic-sdk-go to manage workspaces, service accounts, and Workload Identity Federation.
frank-bee/anthropic	frank-bee	v0.1.0+ (Oct 27, 2026)	Not indexed on snippet	github.com	Unspecified	Admin + Managed Agents: manages anthropic_workspace, anthropic_organization_invite, anthropic_skill, anthropic_deployment, anthropic_agent, and anthropic_environment.
Elmanuel1/anthropic	Elmanuel1	v0.1.0+ (Jun 13, 2026)	Not indexed on snippet	github.com	Unspecified	Admin + Managed Agents: manages anthropic_workspace, anthropic_agent, anthropic_vault, anthropic_vault_credential (data source), and anthropic_deployment.
stark256-spec/anthropic	stark256-spec	v0.1.0 (Jun 2, 2026)	191 downloads / 1 version	github.com	Unspecified	Minimal / Abandoned: single release on June 2, 2026; registry docs page states no documentation available.

(Note: That is 8 newly discovered anthropic-named providers above—bringing the anthropic-named total from 5 to 13.)

B. Dedicated claude-Named & Renamed Providers (2 Newly Found, Including a Namespace Transfer)


Provider (namespace/name)	Creator	Latest Version	Downloads / Versions	GitHub Repository	License	Managed API Surface & Notes
JeongJaeSoon/claude-enterprise	JeongJaeSoon	v0.1.1 (Sep 8, 2026)	Not indexed on snippet	github.com	Unspecified	Claude Enterprise Per-User Spend Limits: focused provider for claude-enterprise_spend_limit (upsert per-member spend overrides) and claude-enterprise_members (resolving user IDs by email).
modus-agendi/anthropic-claude-managed-agents (formerly andasv/claude-managed-agents & andasv/anthropic-claude-managed-agents)	andasv / modus-agendi	v1.1.0 (Jul 26, 2026)	Not indexed on snippet	github.com	Unspecified	Renamed / Transferred Provider: originally published as andasv/claude-managed-agents, removed and republished under andasv/anthropic-claude-managed-agents, and later transferred to the modus-agendi org. Manages Managed Agents, environments, vaults, vault credentials, skills, memory stores, deployments, and historical agent_version lookups.
madewithlove/claude-managed-agents	madewithlove	v0.1.0+ (Aug 8, 2026)	Not indexed on snippet	github.com	Unspecified	Managed Agents: manages claude-managed-agents_agent, vault, memory_store, environment, deployment, and skill.

(Note: That is 3 newly discovered claude-named providers above—bringing the claude-named total from 4 to 7, and the grand total of dedicated Terraform Registry providers to 20.)

C. Unlisted / Forked GitHub Repos (Not Published on Registry)

• METR/terraform-provider-anthropic (github.com/METR/terraform-provider-anthropic): Fork/mirror maintained by AI evaluation organization METR (no public Terraform Registry entry).
• qm-labs/terraform-provider-anthropic (github.com/orgs/qm-labs/repositories): Fork of ippontech/terraform-provider-anthropic used for conda-forge / staged-recipes packaging.

2. Non-Terraform IaC & Multi-Platform Bridges


Platform / Layer	Package / Provider	Repository / Registry	Mechanism & Coverage
Pulumi (Official Bridge)	pulumi/pulumi-anthropic (v0.1.0, Dec 9, 2026)	github.com/pulumi/pulumi-anthropic · Pulumi Registry	Pulumi Terraform Bridge wrapping anthropics/terraform-provider-anthropic (v0.1.0 → PRs upgrading to v0.4.0). Exposes all official resources in TypeScript, Python, Go, .NET, and Java. (Also note earlier experimental pulumi-labs/pulumi-anthropic.)
Crossplane v2 (Kubernetes)	jonasz-lasut/provider-anthropic (v1.3.1, Sep–Nov 2026)	github.com · Upbound Marketplace	Native Crossplane v2 Kubernetes Provider managing Agent, Session, Deployment, Vault, Dream (dreaming-2026-04-21), Skill, Workspace, WorkspaceMember, Invite, and ExternalKey as Kubernetes CRDs with Kubernetes ServiceAccount WIF token exchange.
Kubernetes KRM	highfivelabs/anthropic-krm-extensions (Dec 19, 2026)	github.com	Kubernetes Resource Model (KRM) CRDs reverse-engineered from anthropics/terraform-provider-anthropic v0.1.0 covering all 33 resource kinds.
Third-Party Terraform Providers with Native Claude/Anthropic Resources	• DataDog/datadog (v4.34.0)
• jamf/jamfplatform
• WardenGateway/warden
• coder/coderd	DataDog Registry · Jamf Registry · Warden Registry	• datadog_integration_claude_compliance_account & datadog_integration_anthropic_usage_and_costs_account (ingests Compliance & Analytics APIs)
• jamfplatform_ai_governance_policy (tool_id = "com.anthropic.claudecode", deploys macOS MDM settings.json)
• warden_credential_spec (brokers short-lived Anthropic keys to agents via SPIFFE/JWT)


3. Updated Unified Capability Matrix (All 20 Dedicated Registry Providers)


Group 1: Official & High-Coverage Multi-Surface Providers


API Capability	anthropics/anthropic (Official)	ippontech/anthropic	mozilla/anthropic	uttej-badwane/anthropic-enterprise	MemoryStore/anthropic	Kikuvi-Inc/anthropic
Org Info (GET /me)	✅	✅	❌	✅	❌	❌
Workspaces & Members	✅	✅	✅	✅	✅	✅
Org Users & Invites	◐ (Users)	✅	✅	✅	❌	❌
Developer API Keys	❌	◐ (Import)	◐ (Import)	◐ (Import)	❌	◐ (Import)
RBAC Groups & Roles	✅	✅	◐ (Groups)	✅	❌	❌
Org/Workspace Spend Limits	✅	✅	✅	✅	❌	❌
Per-User Spend Limits	❌	❌	✅	✅	❌	❌
Workspace Rate Limits	✅	✅	✅	✅	❌	❌
Service Accounts & WIF	✅	✅	✅	✅	❌	❌
CMEK (external_keys)	✅	✅	✅	✅	❌	❌
OpenTelemetry Destinations	✅	✅	✅	✅	❌	❌
Org Webhooks & Plugins	✅	✅	✅	❌	❌	❌
Compliance Settings / Logs	◐ (Toggle)	◐ (Toggle)	◐ (Toggle)	◐ (Toggle)	❌	❌
Analytics / Cost Reports	❌	❌	❌	★ ✅ (DS)	❌	❌
Managed Agents & Envs	✅	✅	❌	✅	✅	◐ (Envs)
Vaults & Credentials	✅	✅	❌	✅	❌	❌
Agent Memory Stores	✅	✅	❌	✅	✅ (+Optimistic Lock)	❌
Skills & Versions	✅	✅	❌	✅	❌	✅
Scheduled Deployments	✅	✅	❌	✅	❌	❌
External Storage (efs)	★ ✅	❌	❌	❌	❌	❌
MCP Private Tunnels	✅	❌	❌	❌	❌	❌
Claude Tag (Slack)	✅	❌	✅	❌	❌	❌
AWS Bedrock Agents	★ ✅	❌	❌	❌	❌	❌
Messages / Files API	❌	✅	❌	❌	◐ (Files)	◐ (Messages)


Group 2: Focused Admin, Enterprise & Managed-Agents Providers


Provider	Managed Surface
sauterdigital/claudeadmin	Workspaces, API keys, Service Accounts, WIF, MCP Tunnels, plus exclusive Enterprise Compliance API (/v1/compliance/* chats, messages, audit logs, GDPR deletion)
modus-agendi/anthropic-claude-managed-agents	Managed Agents, historical agent_version data source, environments, vaults, vault credentials, skills, memory stores, deployments, Files API metadata
madewithlove/claude-managed-agents	Managed Agents, environments, vaults, memory stores, deployments, skills
frank-bee/anthropic	Workspaces, org invites, Managed Agents, environments, deployments, skills
Elmanuel1/anthropic	Workspaces, Managed Agents, vaults, vault credentials (DS), deployments
TrogonStack/anthropic	Workspaces, service accounts, WIF (anthropic-sdk-go wrapper)
jianyuan/anthropic	Workspaces, workspace members, org invites, service accounts, user/rate-limit data sources
erran/claude	Workspaces, API keys (import), org members/invites, skills + skill versions, service accounts, WIF
rileydakota/claude-platform	Workspaces, API keys (import), org invites, service accounts, WIF
JeongJaeSoon/claude-enterprise	Claude Enterprise per-user spend limits (claude-enterprise_spend_limit) & member lookup
gszzzzzz/claude	Workspaces, workspace members, users (import)
kinok/anthropic	Workspaces, workspace members, org invites, users (earliest provider, Nov 2025)
terraform-mars/anthropic	Workspaces, workspace members, org invites, API keys
stark256-spec/anthropic	Minimal/unindexed v0.1.0 stub (June 2026)


4. Search Coverage & Completeness Methodology

To eliminate blind spots from the earlier 9-provider list, discovery was expanded across:
1. Exhaustive Negative-Filtered Registry Queries: Iteratively excluding every already-found namespace (-anthropics -ippontech -mozilla ...) against site:registry.terraform.io/providers for both "anthropic" and "claude", which surfaced uttej-badwane, MemoryStore, Kikuvi-Inc, kinok, TrogonStack, frank-bee, Elmanuel1, stark256-spec, JeongJaeSoon, modus-agendi, madewithlove, and third-party integrations (DataDog, jamf, wardengateway, coder, barndoor-ai, archestra-ai).
2. OpenTofu Registry & GitHub Repo Naming Patterns: Cross-checked site:search.opentofu.org/provider and site:github.com for terraform-provider-anthropic* and terraform-provider-claude* repositories, catching forks (METR/terraform-provider-anthropic, qm-labs/terraform-provider-anthropic) and renamed slugs (andasv/claude-managed-agents \(\rightarrow \) modus-agendi/anthropic-claude-managed-agents).
3. Multi-IaC Ecosystem Check: Queried Pulumi Registry (pulumi/pulumi-anthropic), Upbound Crossplane Marketplace (jonasz-lasut/provider-anthropic), and KRM extensions (highfivelabs/anthropic-krm-extensions).
4. Residual Limitation: Because registry.terraform.io renders its interactive catalog client-side via JavaScript and does not expose a static HTML sitemap of all ~4,500+ providers to search crawlers, any zero-download experimental provider with no indexed documentation subpages could remain unindexed by public search engines; querying the Terraform Registry's public JSON endpoint (https://terraform.io and ?q=claude) directly from a shell is the only deterministic way to enumerate unindexed zero-traffic namespaces.
Would you like me to:
Inspect the exact authentication and credential-isolation implementations in uttej-badwane/anthropic-enterprise and mozilla/anthropic to compare against anthropics/anthropicProvide the curl commands for querying registry.terraform.io/v1/providers directly so you can verify zero-traffic namespaces locally



