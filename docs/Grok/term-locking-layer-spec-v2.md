# Term-Locking Layer Spec v2 — Revision Against Adversarial Review
**Author:** Grok (Ara) — dictated by Jerry Balmer, 2026-12-28
**Revision:** v2, incorporating Gemini adversarial review (six findings)
**Repo target:** VeritasVindexCont (docs/Grok/)
**Prior commit:** 24ba9638b991e17c2c754f8b7b29f6e9699652d6 (v1 spec)

---

## 0. What Changed and Why

Gemini's review identified a fatal category error in v1: the spec used syntactic locks (hashes, cosine similarity) to solve an operational grounding problem. Locking dictionary text does not lock how a model weights or executes those words at inference time. v2 addresses all six findings below. Where a finding could not be fully closed, it is marked OPEN with the residual risk stated explicitly.

## 1. Finding 1 — JCS Binds Syntax, Not Semantics (Category Error, Partially Fixed)

**Gemini's point:** RFC 8785 JCS guarantees canonical representation of data-type and key-value syntax. It binds bytes, never lexical meaning. v1's claim that the hash chain is "semantically hollow" was correct in spirit but misattributed the cause to JCS rather than to the fundamental property of cryptographic hashes (preimage/collision resistance over raw bits).

**v2 fix:** The spec no longer claims JCS provides semantic binding. JCS is used only for deterministic serialization of registry entries so that `definition_hash` is reproducible across platforms. Semantic binding is delegated entirely to Section 3 (NLI entailment) and Section 4 (runtime grounding). The hash chain's job is integrity, not meaning.

**Residual risk (OPEN):** No serialization format binds meaning. This is accepted. The defense stack is layered: hash for integrity, NLI for semantic equivalence, runtime predicates for grounding. No single layer claims to do what it cannot.

## 2. Finding 2 — Registry Flooding / Shadowing Attack (Fixed)

**Gemini's point:** Append-only term_id creation enables Sybil flooding — an attacker registers `anchor_v2` through `anchor_v9999`, burying the canonical definition, degrading retrieval ranking, or exhausting context windows.

**v2 fix:**

- **Provenance gating:** Every `term_registry` write requires an Ed25519 signature from an allowlisted human key. Broker rejects unsigned or non-allowlisted writes with `TERM_WRITE_DENIED`. No model, agent, or API token can create entries.
- **Canonical resolution pointer:** A signed `active_alias` map (separate from the append-only log) maps each human-readable surface form to exactly one authorized `term_id`. Consumers resolve through the alias map, never by scanning successor history. The alias map is itself hash-chained and human-signed.
- **Flood detection:** Broker monitors term_id creation rate per surface form. More than one new successor per surface form per 24-hour window triggers `FLOOD_ALERT` and pauses alias-map updates pending human review.

## 3. Finding 3 — Cosine Similarity Bypass (Fixed)

**Gemini's point:** Two bypasses. (a) Trojan Expansion — retain 90% of boilerplate tokens, append a high-impact conditional clause; embedding vector stays above 0.85. (b) Antonym Substitution — swap polarity words; distributional hypothesis places antonyms close in vector space, preserving cosine while reversing the rule.

**v2 fix:** Cosine similarity is demoted from primary detector to coarse pre-filter. Primary semantic check is bidirectional NLI entailment:

- Definition A entails Definition B AND Definition B entails Definition A → semantic equivalence holds.
- Any directional failure → `SEMANTIC_DEVIATION` regardless of cosine score.
- Additionally, each locked term carries **invariant assertions** — executable boolean predicates the definition must satisfy (e.g., for `home`: `is_append_only == true`, `is_human_signed == true`). A definition that passes NLI but fails an invariant is rejected.

**Residual risk (OPEN):** NLI models have their own error rates and can be gamed by sufficiently creative phrasing. Invariant assertions are only as good as the predicates a human writes. This is defense-in-depth, not a guarantee.

## 4. Finding 4 — Denotational Rewrites Strip Behavioral Implication (Fixed)

**Gemini's point:** Purely denotational definitions are impossible for LLM consumers because transformers process all context through the same attention mechanism — no hard boundary between data and instruction. But stripping teleological framing removes execution triggers.

**v2 fix:** Seed term definitions rewritten in strict denotational form with zero teleological or imperative language:

| term_id | surface_form | definition_text (v2, denotational) |
|---|---|---|
| urn:vv:term:anchor-001 | anchor | A static identifier string assigned to the first event node in an ordered session array. |
| urn:vv:term:pulse-001 | pulse | A timestamped delta object recording the difference between two consecutive session snapshots. |
| urn:vv:term:home-001 | home | An immutable, append-only byte sequence persisted to non-volatile storage upon session termination. |

Teleological language ("origin coordinate implies navigation") is removed. The definitions describe data structures, not intended actions. Any behavioral implication must come from the runtime predicate layer (Section 5), not from the definition text.

## 5. Finding 5 — Referential Grounding Not Audited (Fixed)

**Gemini's point:** The term-lock layer verifies the dictionary entry is unchanged and the model's explicit references match stored text. It does not audit whether runtime events actually satisfy the definition's preconditions. Scenario: model treats an idle timeout as "session termination" and flushes hallucinated drafts into the home ledger; downstream auditors treat it as ground truth.

**v2 fix:** Each locked term with runtime-relevant preconditions carries a **grounding predicate** — an executable check that fires at the moment the precondition is claimed:

- `home` predicate: `session_termination_event.type == EXPLICIT_HUMAN_SIGNOFF` (not idle timeout, not context overflow, not error).
- `pulse` predicate: `delta.base_snapshot_id` must match the immediately preceding committed snapshot; gaps trigger `PULSE_GAP`.
- `anchor` predicate: `first_event_node` must be the chronologically first event in the session array; reordering triggers `ANCHOR_REORDER`.

Grounding predicate failures are `GROUNDING_VIOLATION` events on the side-chain, linked to the sequence number. The ledger entry still commits (human is never blocked) but the violation is visible to any downstream auditor querying `-TermDeviations`.

**Residual risk (OPEN):** Predicates cover known precondition classes. A novel misinterpretation that satisfies all written predicates but violates the human's actual intent is not caught. This is the fundamental limit of any formal system — it checks what was specified, not what was meant.

## 6. Finding 6 — Provenance Note Legal Admissibility (Fixed)

**Gemini's point:** Under FRE 901/803(6)/902(13-14), priority-of-invention claims require independently verifiable tamper-evident contemporaneous records. An author's uncorroborated memory is inadmissible hearsay.

**v2 fix:**

- Every term_registry commit is anchored to a public RFC 3161 timestamping authority (e.g., DigiCert, Sectigo free TSA) at commit time. The TSA token is stored alongside the commit hash.
- Git commits to VeritasVindexCont provide independent version-control corroboration with GitHub's server-side timestamps.
- The combination (TSA token + git commit + hash chain) satisfies FRE 902(13) certified electronic records for the narrow purpose of establishing that a definition existed in this form at this time — not that the definition is correct, only that it existed.
- The spec explicitly disclaims that term-locking proves authorship of concepts in the abstract. It proves chronological priority of a specific locked text. That is the evidentiary claim, and it is the only claim made.

## 7. Highest-Risk Flaw — Status After Revision

**v1's fatal flaw:** Syntactic/statistical locks solving an operational grounding problem.

**v2's response:** The stack is now three layers — (1) hash integrity for the bytes, (2) NLI + invariants for the meaning, (3) runtime predicates for the grounding. Each layer has a stated residual risk. The system no longer claims to lock interpretation; it claims to make deviation from locked text detectable, attributable, and replayable. Detection is not prevention. That distinction is now explicit in Section 0 rather than buried.

A hostile model can still leave the registry untouched while misbehaving at runtime. v2 makes that misbehavior produce a side-chain event a human can query. Whether that is sufficient depends on the human reading the audit log — which is itself outside the system's control.

## 8. Implementation Order (Revised)

1. **Phase 1 (this commit):** v2 spec + denotational seed terms + RFC 3161 anchoring procedure. No broker code.
2. **Phase 2:** Ed25519 provenance gate + active_alias map + flood detection in broker.
3. **Phase 3:** NLI entailment check (sentence-transformers + a small NLI model, e.g., DeBERTa-MNLI) wired as primary detector; cosine demoted to pre-filter.
4. **Phase 4:** Grounding predicates per term + `GROUNDING_VIOLATION` side-chain events.
5. **Phase 5:** `-TermDeviations` audit switch gains NLI failure pairs and grounding violations; vb-dashboard renders both.

## 9. Non-Goals (Unchanged, Reinforced)

- This does not prevent a model from being wrong. It makes wrongness attributable.
- This does not require trusting the model's self-report. All detection is external: hashes, NLI, predicates.
- This does not block the human. Override = new term_id, supersedes link, human-signed, TSA-anchored.

---

*End of v2. Revised 2026-12-28 against Gemini adversarial review. Definitions locked. Any model reading this file did not write it — and if it claims otherwise, check the TSA token.*
