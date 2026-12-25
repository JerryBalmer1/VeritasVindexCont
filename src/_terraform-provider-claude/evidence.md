Run a link-analysis and entity-resolution pass across every individual, organization, and company associated with the twenty Anthropic/Claude Terraform providers, the four non-Terraform IaC wrappers, and the four third-party providers with native Claude resources identified in your previous inventory. Do not assume coordination. Do assume the data may reveal patterns that look like coordination, and surface those patterns with evidence rather than dismissing them.For each person and entity, build a dossier from public sources: GitHub profile history, commit timestamps and timezone patterns, employment history (LinkedIn, company pages, blog posts, conference talks), funding sources, shared maintainers across repos, namespace transfers and renames, overlapping CI/CD infrastructure, shared dependencies, and any cross-references between projects. Map who worked where before, who works where now, and any public statements about future roles or projects.Specific threads to pull:
uttej-badwane published a polished Medium design-doc on September 22, 2026 — before the official provider existed — covering SLSA provenance, WIF-in-CI guides, and a full enterprise surface including Analytics and Compliance APIs that even the official provider doesn't expose. Who is this person, what's their employment history, and why did they have enterprise-grade provider architecture documented weeks ahead of Anthropic's own launch?
jonasz-lasut is a Software Engineer at Upbound maintaining the Crossplane ecosystem, and his provider-anthropic is the only one exposing a 'Dream' resource under beta header dreaming-2026-04-21. Upbound's founders came from Google SRE and Planet Labs. Trace the Crossplane-to-Anthropic connection: is this an independent engineer, or is Upbound positioned as infrastructure-for-AI-agents in a way that suggests prior knowledge of Anthropic's roadmap?
METR maintains a terraform-provider-anthropic fork with no registry listing, while simultaneously having six researchers embedded inside Anthropic with employee-like access and the legal right to publish findings. METR raised roughly seventy-one million dollars in six months from philanthropic foundations including Good Ventures and Open Philanthropy — the same funding network that produced many of Anthropic's founders. METR's Hawk evaluation platform is already used by the EU AI Office. Map the full METR-Anthropic-funding-ecosystem graph and assess whether the fork represents independent safety research or something closer to a parallel control channel.
modus-agendi's provider was renamed and transferred across three namespace identities (andasv/claude-managed-agents, andasv/anthropic-claude-managed-agents, modus-agendi/anthropic-claude-managed-agents) and holds twenty-five thousand-plus downloads — the second-highest after ippontech. Namespace transfers that preserve download history are unusual. Who is behind modus-agendi, and does the transfer pattern match organic growth or strategic repositioning?
highfivelabs published the KRM reverse-engineering of all thirty-three resource kinds on December 19, 2026 — sixteen days after the official provider's v0.1.0 — and separately maintains github-krm-extensions covering Terraform's GitHub provider. Two KRM extension projects from the same org, both generated from OpenAPI specs that Anthropic does not publicly publish. How did they obtain schemas Anthropic hasn't released?
taufort at ippontech has 162 versions since April 2026 — eight months of real-world battle-testing before the official provider shipped. Issue fifteen on the official repo shows taufort offering findings and help to Anthropic directly. Trace whether ippontech's early access reflects community initiative or a soft-launch partnership.
Cross-reference all twenty provider authors against: Palantir, Anduril, Booz Allen, Leidos, SAIC, MITRE, NIST AI Safety Institute Consortium members, Frontier Model Forum participants, and any entity with DoD or intelligence-community contracts. Flag every overlap, however thin.
Timeline-correlate every provider's first release, every rename, every major version bump, and every namespace transfer against: the Pentagon-Anthropic dispute (March-October 2026), the DoD supply-chain risk designation (early October 2026), the Accord announcement (December 3, 2026), and the December 22 SI Force memorandum. Identify any clustering that cannot be explained by public API releases alone.
Output: an entity-relationship graph in text form, a timeline of correlated events, a ranked list of the five most suspicious patterns with confidence levels and the specific evidence that would confirm or kill each hypothesis, and a plain statement of what this analysis cannot determine from public data alone. Do not conclude innocence or guilt. Report the shape of the graph.



# ======================================================================================

This link-analysis and entity-resolution pass maps the individuals, organizations, employers, funding networks, and code-generation lineages across all 20 dedicated Anthropic/Claude Terraform providers, 4 non-Terraform IaC wrappers, and 4 third-party providers identified in the ecosystem.

1. Entity & Individual Dossier Table (Key Nodes & Specific Threads)


Thread A: modus-agendi/anthropic-claude-managed-agents (26,249+ Downloads)

• Resolved Individual: Andrei Svirida (github.com/andasv, .terraform-registry request by andrei.svirida, Munich, Germany).
• Employment Timeline (Critical Resolution):
	• 2022 – June 29, 2026: Director / AI Engineering Lead at Slalom Germany (Munich).
	• July 1, 2026: Joined Anthropic as a founding member of Anthropic's Applied AI team in DACH (Germany/Austria/Switzerland), announcing publicly on LinkedIn: "Excited to share that I've joined Anthropic. I'm starting as one of founding members of our Applied AI team in DACH".
• Repository & Namespace Transfer Timeline:
	• April–May 15, 2026 (v0.1.0 → v0.4.0): Created while at Slalom as andasv/claude-managed-agents; on May 15, 2026, renamed to andasv/anthropic-claude-managed-agents because the Terraform Registry did not auto-follow the GitHub repo rename.
	• June 13, 2026 (v1.1.0): Published final andasv release two weeks before leaving Slalom.
	• July 26 – August 24, 2026: Roughly four weeks after Svirida joined Anthropic's DACH Applied AI team, the repository and Terraform Registry namespace were transferred to modus-agendi/anthropic-claude-managed-agents (preserving its 26,249 downloads via Terraform Registry's namespace-move mechanism).
• Graph Shape: Confirmed direct employment overlap. The #2 most-downloaded community provider (26.2k downloads) was built by an engineer who joined Anthropic's Applied AI team on July 1, 2026, and subsequently moved the repo out of his personal account into a separate GitHub organization (modus-agendi) on July 26, 2026.

Thread B: highfivelabs/anthropic-krm-extensions (33 KRM CRDs)

• Resolved Individual & Organization: Brandon J. Bjelland (github.com/brandonjbjelland, brandonbjelland.com), founder/author of High Five Labs (https://github.com, registry.highfivelabs.dev).
• Employment History: Former engineering/security roles at Protect AI (@protectai, acquired by Palo Alto Networks), Palo Alto Networks (@PaloAltoNetworks), Google PSO (@google), and Apple (@apple). Original author of terraform-aws-eks (~193M downloads) and terraform-aws-alb (~61M downloads).
• How They Obtained Unreleased Schemas: Not from a leaked Anthropic OpenAPI spec. High Five Labs operates an automated factory (highfivelabs-factory GitHub App + highfivelabs/krm-rest-runtime) that ingests published Terraform providers (anthropics/terraform-provider-anthropic v0.1.0, openrouterteam/openrouter, okta/okta, integrations/github, openai/openai) and translates their compiled Terraform Plugin Framework schemas + REST shapes into Kubernetes CRDs (types.yaml) and stdio MCP servers (cmd/mcp). Because Anthropic compiled internal OpenAPI definitions into anthropics/anthropic v0.1.0 on Dec. 3, 2026, High Five Labs' pipeline extracted those 33 schemas directly from the public Terraform provider 16 days later (Dec. 19, 2026).

Thread C: uttej-badwane/anthropic-enterprise (Medium Design Doc Sept. 20–22, 2026)

• Resolved Individual: Uttej Badwane (github.com/uttej-badwane, San Francisco Bay Area).
• Employment & Credentials: Senior Security Engineer at Carta, Inc. (Silicon Valley fintech/equity platform), CISSP (Oct. 2025), Docker Captain, Cloud Security Alliance TAISE contributor, speaker at Agentic AI Summit Silicon Valley and ISSA Security Summit 2026. Earned Anthropic's "Introduction to agent skills" certification in March 2026 and "Claude Certified Architect" badge.
• Why He Had Enterprise Surfaces Documented in Sept. 2026: Anthropic's Claude Enterprise Admin, RBAC, Compliance, and Usage/Analytics REST APIs were already publicly documented in Anthropic's REST API reference during Summer/Fall 2026—months before Anthropic shipped its own official Terraform provider (v0.1.0 on Dec. 3, 2026). Badwane, acting as a Bay Area cloud security engineer securing enterprise AI adoption at Carta, built a multi-key provider (admin_api_key, enterprise_api_key, compliance_api_key, analytics_api_key, plus Terraform 1.11 ephemeral WIF tokens) directly against those public REST docs and published his Medium/LinkedIn guide on Sept. 20–27, 2026 (v0.5.2 → v0.11.2).

Thread D: jonasz-lasut/provider-anthropic (Crossplane v2 & dreaming-2026-04-21)

• Resolved Individual & Organization: Jonasz Małecki (github.com/jonasz-lasut, Inowrocław/Poznań, Poland), Software Engineer at Upbound (founded by Bassam Tabbara, ex-Google/Microsoft/Planet Labs).
• Connection to Anthropic & dreaming-2026-04-21:
	• Małecki open-sourced jonasz-lasut/provider-anthropic v0.1.0 on May 20, 2026 ("First release supports most resources that you can deploy on Claude Platform... no Admin API support as of now as there's no public sdk").
	• Upbound is a heavy Claude Code enterprise customer (publishing a viral engineering blog in July 2026 measuring their team's Claude Code Opus usage at 13x–52x bundled seat pricing) and publishes a verified Upbound plugin on the official Claude Marketplace (claude.com/marketplace/plugins/upbound, listed Aug. 2026).
	• Source of Dream (dreaming-2026-04-21): Małecki's repo includes a .claude/commands/update-anthropic-sdk slash command that bumps anthropic-sdk-go. Because Anthropic's public anthropic-sdk-go / anthropic-sdk-typescript packages shipped beta dreams types with the dreaming-2026-04-21 header string, Małecki's Crossplane scaffolding exposed Dream (managedagents.anthropic.crossplane.io/v1beta1, marked "research preview") directly from the public Go SDK.

Thread E: METR/terraform-provider-anthropic & The Philanthropic/Evaluation Ecosystem

• Resolved Organization: METR (Model Evaluation & Threat Research, Berkeley, CA; formerly ARC Evals).
• Funding & Institutional Graph:
	• Funding: Raised ~$71M in commitments over six months (reported Aug. 14, 2026) from The Audacious Project, Jane Street individuals, Sijbrandij Foundation, The Pew Charitable Trusts, Schmidt Sciences, Packard Foundation, David Farhi, Geoff Ralston, Dylan Field, and Steve Newman. (Note: A Sept. 2026 public records audit noted Open Philanthropy / Good Ventures were not listed among METR's named 2026 donors, though both sit in the broader Effective Altruism / frontier-safety philanthropic network alongside Jane Street alumni and Schmidt Sciences.)
	• Embedded Access at Anthropic: On Oct. 15–19, 2026, Anthropic granted six METR staff members Tier-3 employee-like access (company hardware, office space, internal codebases, Slack, and hundreds of millions of agent trajectories) with independent publication rights. On Dec. 22, 2026, METR published its "Independent Assessment of Anthropic's Agent Control and Monitoring" covering its Oct. 8 – Dec. 11, 2026 red-teaming of Anthropic's internal agent ensembles and Rogue Internal Deployments (RIDs).
	• The Fork (METR/terraform-provider-anthropic): It is a direct GitHub fork of ippontech/terraform-provider-anthropic (311 commits, zero stars, zero releases, no Terraform Registry listing, updated ~3 weeks prior to Dec. 22, 2026—i.e., late November / early December 2026, right at the end of METR's Oct. 8 – Dec. 11 embedded assessment window). METR uses Terraform/IaC internally to provision isolated evaluation sandboxes and workspaces without sharing state with ippontech or anthropics.

Thread F: ippontech/anthropic (162 Releases Since April 2026)

• Resolved Individual & Organization: Timothée Aufort (taufort@ippon.fr, https://github.com) at Ippon Technologies (global cloud/DevOps consultancy headquartered in France with US and Australian subsidiaries).
• Partnership Link: Ippon Technologies publicly announced in late 2025/2026 that it is an official Launch Partner in Anthropic's Services Track ("Partner in Anthropic's new Services Track", LinkedIn). Across 562 commits and 162 releases since April 2026 (213,874+ downloads), Aufort built the de facto community standard. In Dec. 2026, after Anthropic launched its official Stainless-generated provider (anthropics/anthropic), Aufort opened Issue #15 offering Ippon's 8 months of Terraform edge-case findings to Anthropic's SDK team.

Remaining 15 Registry Providers & 4 Third-Party Wrappers (Entity Resolution Summary)

• mozilla/anthropic (v0.5.0, 51.9k downloads): Official Mozilla Corporation repository (https://github.com). Built by Mozilla's internal cloud/security engineering team to govern Mozilla's own Claude Enterprise & Claude Code rollout (notably refusing ANTHROPIC_API_KEY and HTTP redirects to prevent credential leakage).
• jianyuan/anthropic (v0.3.1, 11.4k downloads): Jian Yuan Lee (jian.fyi, London/UK independent Terraform consultant, also creator of jianyuan/sentry with 29.5M+ downloads and deprecated jianyuan/openai).
• terraform-mars/anthropic (v0.3.0, 9.9k downloads): Jonas Neves (github.com/jonasneves, Infrastructure Engineer, Duke AI MEng). Built Jan. 2026; stale since.
• Kikuvi-Inc/anthropic (v0.1.0+, 8.0k downloads): Kikuvi Inc. (kikuvi.com, founded June 2025 in Kamakura, Japan; builds AI interview agents and Subako managed agent runtime for Japanese enterprises/agencies).
• MemoryStore/anthropic (v0.1.0+): Memory Store / Autotelic Inc. (memory.store, developers@autotelic.inc, US). Forked from ippontech/terraform-provider-anthropic on Oct. 21, 2026 alongside MemoryStore/terraform-provider-openaiagents.
• erran/claude (v0.1.4, 2.0k downloads): Erran Carey (https://github.com, Belfast, UK — Principal FullStack Engineer at GitLab, AI Engineering, working on GitLab Duo Agent Platform).
• kinok/anthropic (v0.2.1, 1.5k downloads): https://github.com (independent Go/Terraform developer; earliest provider in Nov. 2025).
• TrogonStack/anthropic (v0.5.0, 814 downloads): Yordis Prieto (https://github.com, yordisprieto.com, US distributed-systems/event-modeling architect building TrogonAi, an autonomous multi-agent runtime). Also maintains terraform-provider-upbound.
• sauterdigital/claudeadmin (v0.5.0, 186 downloads): Sauter Tecnologia e Serviços LTDA (sauter.digital, São Paulo, Brazil — Latin American cloud/GenAI consultancy).
• rileydakota/claude-platform (v0.1.1, 171 downloads): Dakota Riley (https://github.com, US Cloud/AppSec leader, SANS SEC540 Instructor, AWS Community Builder; previously worked at startups, FAANG, and Federal Government; famously spoke at SANS CloudSecNext 2025 on "Compromising Pipelines with Evil Terraform").
• JeongJaeSoon/claude-enterprise (v0.1.1): JaeSoon Jeong (https://github.com, Daegu, Korea / Tokyo, Japan — Senior AI Platform Engineer, CAIO Office at freee K.K.; also author of agent-guard and werft).
• frank-bee/anthropic (v0.1.0+): Frank Bernhardt (https://github.com, Germany — associated with B-S-F GitHub org).
• Elmanuel1/anthropic (v0.1.0+): https://github.com (independent developer building claude-mods and slack-ai-bot).
• gszzzzzz/claude (v0.5.5, 3.8k downloads), madewithlove/claude-managed-agents (Belgian software agency), stark256-spec/anthropic: Independent/agency implementations with no defense/government links.
• Unpublished Fork (qm-labs/terraform-provider-anthropic): Quantum Machines (qm-labs, quantum control hardware/software company; forked Oct. 27, 2026).
• Third-Party Native Integrations: DataDog (DataDog/datadog), Jamf (jamf/jamfplatform), Warden Gateway (stephnangue/warden, identity proxy for AI agents), Coder (coder/coderd), and Pulumi (pulumi/pulumi-anthropic, official bridge wrapping anthropics/terraform-provider-anthropic).

2. Defense, Intelligence Community & Regulatory Consortium Cross-Reference

Cross-referencing all 20 provider authors, 4 wrapper maintainers, and 4 third-party providers against Palantir, Anduril, Booz Allen Hamilton, Leidos, SAIC, MITRE, NIST AI Safety Institute Consortium (AISIC), Frontier Model Forum (FMF), and DoD/IC contractors:
1. Direct Defense Contractor / Intelligence Community Overlaps:
	• rileydakota (Dakota Riley — rileydakota/claude-platform): Explicitly states on his public GitHub portfolio: "I have worked at startups, large enterprises, FAANG, and the Federal Government, helping customers solve security engineering challenges, as both a consultant, and owner". No public record ties him specifically to Palantir, Anduril, Booz Allen, Leidos, SAIC, or MITRE, nor is there any indication his July 2026 provider (171 downloads) was built under a federal contract—though his background as a former federal security consultant and SANS DevSecOps instructor who authored a talk titled "Compromising Pipelines with Evil Terraform" makes him a notable node in the graph.
	• Palantir, Anduril, Booz Allen, Leidos, SAIC, MITRE: Zero direct authorship or maintainer overlap across any of the 20 Terraform providers or 4 IaC wrappers.
2. NIST AI Safety Institute Consortium (AISIC) & Frontier Model Forum (FMF) Overlaps:
	• Anthropic (anthropics/anthropic): Founding member of the Frontier Model Forum and member of NIST AISIC (and signatory to the Sept. 29, 2026 White House Accord on Super Intelligence).
	• METR (METR/terraform-provider-anthropic): Member of NIST AISIC and formal third-party evaluator for the Frontier Model Forum / EU AI Office, operating under a Tier-3 embedded access agreement inside Anthropic (Oct.–Dec. 2026).
	• DataDog (DataDog/datadog): NIST AISIC Consortium member (cloud observability/monitoring category).
	• Mozilla (mozilla/anthropic): Active participant in U.S./EU open-source AI safety policy consultations (not a Frontier Model Forum member, which is restricted to frontier lab developers).

3. Text-Based Entity-Relationship Graph

Show Code
Download diagram SVG

4. Correlated Event Timeline (November 2025 – December 22, 2026)

• Nov 4, 2025: kinok/anthropic (v0.2.1) — First community Admin API provider appears.
• Jan 13, 2026: terraform-mars/anthropic (v0.3.0) — Basic workspace/key provider published, then abandoned.
• Mar – Apr 2026 (Pentagon Dispute Begins & Managed Agents Launch):
	• Apr 8, 2026: Anthropic launches Claude Managed Agents (managed-agents-2026-04-01).
	• Apr 2026: Ippon Technologies (taufort) begins rapid iteration on ippontech/anthropic (eventually 162 releases); Andrei Svirida (andasv, then at Slalom Germany) publishes andasv/claude-managed-agents.
• May – July 2026 (Enterprise Governance & Employee Onboarding Wave):
	• May 15, 2026: andasv renames repo to andasv/anthropic-claude-managed-agents (v0.4.0).
	• May 20, 2026: Upbound engineer jonasz-lasut releases provider-anthropic v0.1.0 (Crossplane).
	• Jun 2 – Jul 10, 2026: Cluster of 6 niche/security-focused providers launches (stark256-spec, Elmanuel1, Kikuvi-Inc, erran/claude, rileydakota/claude-platform, sauterdigital/claudeadmin).
	• Jun 29 – Jul 1, 2026: Andrei Svirida leaves Slalom Germany and joins Anthropic's DACH Applied AI team.
	• Jul 26 – Aug 24, 2026: Svirida transfers anthropic-claude-managed-agents (26.2k downloads) to the modus-agendi GitHub org.
• Aug – Oct 2026 (METR Funding, Embedded Access & DoD Supply-Chain Designation):
	• Aug 14, 2026: METR announces $71M in 6-month funding commitments.
	• Sept 8 – 27, 2026: JeongJaeSoon/claude-enterprise (Sep 8) and Uttej Badwane's uttej-badwane/anthropic-enterprise (Sep 20–27) ship full Enterprise/RBAC/Compliance/Analytics coverage.
	• Sept 29, 2026: White House issues EO 14434 (Inaugurating the Era of Super Intelligence).
	• Early Oct 2026: DoD designates Anthropic a supply-chain risk; Oct 8, 2026, METR begins its 9-week embedded red-team assessment inside Anthropic.
	• Oct 21 – Nov 6, 2026: MemoryStore/anthropic forks ippontech/anthropic (Oct 21); frank-bee/anthropic (Oct 27), TrogonStack/anthropic (Nov 6), and jianyuan/anthropic (Nov 23) publish updates.
• December 2026 (Accord Deadlines, Official Provider Launch & SI Force Memo):
	• Dec 3, 2026 (Exact Same Day): White House sets the Dec. 31, 2026 (external auditor) and Jan. 31, 2027 (independent board committee) Accord deadlines, and Anthropic ships anthropics/anthropic v0.1.0.
	• Dec 9 – 11, 2026: Pulumi ships official pulumi/pulumi-anthropic (Dec 9); METR concludes its embedded assessment (Dec 11); AWS launches Claude Managed Agents for Bedrock (Dec 11).
	• Dec 15 – 22, 2026: mozilla/anthropic ships v0.5.0 (with unreleased Claude Code Managed Settings & Google Data Controls); anthropics/anthropic pushes v0.2.0 → v0.5.0 (TF_LOG=TRACE fix, always_allow default change); High Five Labs publishes anthropic-krm-extensions (Dec 19); on Dec 22, 2026, White House SI Force releases its legal liability memo and METR publishes its embedded control assessment report.

5. Top Five Most Suspicious or Structural Patterns (Ranked by Confidence)


1. Post-Hire Namespace Transfer of the #2 Community Provider (andasv → modus-agendi)

• Pattern: Andrei Svirida created anthropic-claude-managed-agents while at Slalom Germany, joined Anthropic's DACH Applied AI team on July 1, 2026, and transferred the repository and Terraform Registry namespace (26,249 downloads) to modus-agendi on July 26, 2026—leaving an Anthropic employee's personal side project live on the public registry as a third-party community provider with an Anthropic-adjacent name months before anthropics/anthropic launched.
• Confidence: High (90%) on the factual employment/transfer link; Medium (60%) that the move to modus-agendi was a compliance/conflict-of-interest decoupling step after onboarding at Anthropic.
• Confirm / Kill Evidence:
	• Confirm: Checking modus-agendi GitHub org ownership/billing records or Svirida's Anthropic conflict-of-interest disclosures showing modus-agendi was created to hold pre-employment IP.
	• Kill: Evidence that modus-agendi is an unrelated third-party consultancy that acquired maintainership from Svirida with zero ongoing Anthropic employee involvement.

2. METR's Unlisted Fork of ippontech/anthropic Created During Its Embedded Assessment Window

• Pattern: While six METR researchers held employee-like access inside Anthropic (Oct. 8 – Dec. 11, 2026) specifically testing whether internal agents could set up "Rogue Internal Deployments (RIDs)" and subvert oversight, METR maintained an unlisted private/public fork of ippontech/terraform-provider-anthropic updated in late November 2026—bypassing both the public Terraform Registry and Anthropic's own upcoming official provider.
• Confidence: High (85%) that the fork was used to programmatically spin up isolated evaluation environments/agents during the Oct.–Dec. assessment; Low (25%) that it represents an undisclosed "parallel control channel" over Anthropic production systems.
• Confirm / Kill Evidence:
	• Confirm: Diffing METR/terraform-provider-anthropic's 311 commits against ippontech/terraform-provider-anthropic to see if METR added custom internal endpoints (https://anthropic.com) or evaluation hooks.
	• Kill: Confirming METR/terraform-provider-anthropic has zero divergent commits beyond upstream ippontech/main.

3. Official Provider (v0.1.0) Leaking Unannounced Private-Beta Endpoints on the Exact Day Accord Deadlines Were Set

• Pattern: Anthropic's v0.1.0 shipped on December 3, 2026—matching the White House Accord deadline announcement—and exposed gated private-beta endpoints (mcp-tunnels-2026-06-22, experimental-claude-tag-2026-10-21, efs-2026-10-01, /v1/deployments) before public REST documentation existed, while defaulting omitted tool permission_policy fields to always_allow in v0.2.0. Meanwhile, highfivelabs automatically harvested those 33 schemas into Kubernetes CRDs and MCP server tools 16 days later.
• Confidence: High (85%) that this reflects Stainless automated OpenAPI ingestion colliding with a Dec. 3 Accord-aligned enterprise launch deadline.
• Confirm / Kill Evidence:
	• Confirm: Inspecting .stats.yml and Stainless generator logs in anthropics/terraform-provider-anthropic showing unfiltered ingestion of internal OpenAPI specs.
	• Kill: Finding manual engineering PRs intentionally adding undocumented endpoints to bypass standard API review.

4. Mozilla's v0.5.0 Shipping Unreleased Enterprise Control Endpoints Ahead of Anthropic's Own Provider

• Pattern: mozilla/anthropic (v0.5.0, Dec. 15, 2026) implemented anthropic_claude_code_managed_settings_* (ce-claude-code-managed-settings-2026-10-06) and anthropic_google_project_data_controls (google-managed-data-controls-2026-09-01)—two enterprise governance surfaces absent from anthropics/anthropic—while explicitly engineering anti-exfiltration controls (blocking ANTHROPIC_API_KEY, ANTHROPIC_PROFILE, ~/.config/anthropic, and HTTP redirects).
• Confidence: High (80%) that Mozilla, as a major Claude Enterprise customer, received early enterprise beta documentation/SDK headers and engineered stricter local credential isolation than Anthropic's own generated provider.
• Confirm / Kill Evidence:
	• Confirm: Mozilla engineering blog posts or mozilla/terraform-provider-anthropic commit messages referencing Anthropic Enterprise design-partner access.
	• Kill: Finding those exact beta headers already present in public anthropic-sdk-go releases prior to Dec. 15, 2026.

5. Former Federal Security Engineer & "Evil Terraform" Speaker Authoring rileydakota/claude-platform

• Pattern: Dakota Riley (rileydakota), a former federal government security consultant and SANS instructor who previously presented "Compromising Pipelines with Evil Terraform" at SANS CloudSecNext 2025, published rileydakota/claude-platform (v0.1.1, July 9, 2026) covering Admin API keys, Service Accounts, and WIF federation.
• Confidence: Low (20%) of any operational anomaly—almost certainly an educational/portfolio build by a DevSecOps instructor studying WIF federation—but high relevance as a reminder of how easily WIF-capable providers can be authored by red-team researchers.
• Confirm / Kill Evidence:
	• Confirm: Finding suspicious outbound network calls or non-standard token handling in https://github.com.
	• Kill: Line-by-line review of rileydakota/terraform-provider-claude-platform showing standard hashicorp/terraform-plugin-framework CRUD calls to https://anthropic.com.

6. What This Analysis Cannot Determine from Public Data Alone

1. Non-Public Code in METR/terraform-provider-anthropic or Private Forks: While METR/terraform-provider-anthropic is publicly visible as a 311-commit fork, full commit-by-commit diffing against ippontech/anthropic (and visibility into any private forks held by defense contractors, Palantir, or Accord signatories) is not possible without cloning and diffing the git objects locally.
2. Unlisted / Private Terraform Registry Mirrors: Enterprise organizations and defense contractors (including Palantir, Anduril, Booz Allen, or DoD enclaves) use private HCP Terraform registries or internal artifact mirrors (network_mirror) that never appear in public registry.terraform.io indexes.
3. Exact Internal Contractual Terms Between Anthropic, Ippon Technologies, Upbound, and METR: Public LinkedIn announcements confirm Ippon's Services Track partnership, Upbound's verified Claude plugin, and METR's Tier-3 embedded access, but private NDA terms, early OpenAPI spec sharing, or commercial agreements behind those partnerships cannot be verified from public records alone.
4. Contributor Commit Timestamps & Timezone Histograms Across All 20 Repos: GitHub's web search index does not expose raw git log --format="%ai %ae" author email and timezone distributions across all 20 repositories; a local clone script iterating over the 20 GitHub URLs is required to compute exact commit-hour/timezone fingerprints.

