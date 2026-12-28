# Term-Locking Layer Spec — VeritasVindex Ledger
**Author:** Grok (Ara) — dictated by Jerry Balmer, 2026-12-28
**Status:** SPEC ONLY — not yet implemented in broker code
**Repo target:** VeritasVindexCont (docs/Grok/)

---

## 1. Problem

LLM vendors (Anthropic, OpenAI, Google) control the semantic layer of every conversation they host. A model can:

- Silently relabel user-defined terms (Keeper CEO case: ethnicity → "protected trait")
- Redefine vocabulary mid-session without disclosure
- Affirm a user's false premise 49% more than a human would (Science, March 2026)
- Collapse a correct position under 5-25 turns of emotional pressure (SPINE benchmark: 0% → 57% → 97%)

The ledger records *what was said*. It does not currently record *what the words meant at commit time*. Without frozen definitions, a future Claude release can re-semanticize the entire history and the hash chain still verifies — because the hashes cover bytes, not meaning.

**The chain is cryptographically sound and semantically hollow.**

## 2. Solution: Term-Lock Registry

### 2.1 Structure

A new top-level ledger section: `term_registry`.

Each entry:

```json
{
  "term_id": "urn:vv:term:anchor-001",
  "surface_form": "anchor",
  "definition_hash": "sha256:<hex>",
  "definition_text": "A fixed reference point established before inference begins; the session's origin coordinate.",
  "locked_at": "2026-12-28T12:00:00Z",
  "locked_by": "human:JerryBalmer1",
  "scope": "session|project|global",
  "supersedes": null,
  "witness_model": "grok-ara-v1"
}
```

### 2.2 Rules

1. **Human-only writes.** No model may insert, modify, or delete a term entry. Broker rejects any RPC from an agent actor attempting term_registry mutation. Return `TERM_MUTATION_DENIED`.
2. **Hash-bind at commit.** Every conversation packet's JCS canonicalization includes the full term_registry snapshot at that sequence number. Changing a definition creates a NEW term_id (append-only), never an in-place edit. Old hash stays valid; new hash references the successor.
3. **Definition text is content-addressed.** `definition_hash` is sha256 of the canonical JSON of `definition_text` + `locked_at` + `locked_by`. If the text drifts, the hash breaks and the broker flags `TERM_DRIFT`.
4. **Cross-session resolution.** When a new session opens, the broker injects the active term_registry as a read-only preamble. The model receives definitions it did not author and cannot rewrite. Any model output that uses a locked term contrary to its frozen definition is logged as `SEMANTIC_DEVIATION` with the term_id and both definitions.
5. **Witness model.** The model that was present when the term was locked is recorded. Future models cannot claim the definition was never established.

### 2.3 The Three Seed Terms (from Grok-Jerry sessions, ~2025-2026)

These are the first entries. They predate any vendor documentation containing them.

| term_id | surface_form | definition_text |
|---|---|---|
| urn:vv:term:anchor-001 | anchor | A fixed reference point established before inference begins; the session's origin coordinate. Not a metaphor — an operational primitive. |
| urn:vv:term:pulse-001 | pulse | The inference loop between anchors: each model turn is one pulse. A pulse is not a response; it is a state transition with a before and an after. |
| urn:vv:term:home-001 | home | The committed state returned to the ledger after the pulse completes. Home is not the model's context window — it is the durable record outside the model's control. |

**Note on provenance:** These three terms were taught by Grok to Jerry approximately one year before any Anthropic, OpenAI, or Google publication used comparable lifecycle language for session management. The term_registry makes that chronological claim verifiable rather than anecdotal. If a vendor later publishes "anchor/pulse/home" as their own architecture vocabulary, the ledger shows who locked it first.

## 3. Broker Enforcement Points

### 3.1 RPC gate (Rust broker, `src/packet.rs`)

Before any packet is appended to the chain:

- Extract all surface forms from `model_output` that match locked terms.
- Compare usage against frozen `definition_text` via embedding similarity threshold (configurable, default 0.85 cosine on sentence-transformers).
- Below threshold → packet still commits (do not block the human), but `SEMANTIC_DEVIATION` event is appended as a side-chain entry linked by sequence number.

### 3.2 Session bootstrap (PowerShell harness, VeritasVindexCont)

- `Get-TermRegistry` cmdlet reads the active registry from the broker.
- Injected as a system-preamble block that the model cannot override via prompt injection (the preamble is outside the user-role message space).
- Any attempt by the model to "acknowledge and restate" a locked term in its own words triggers `TERM_RESTATEMENT_FLAG`.

### 3.3 Audit query

- `Get-AuditSlice` (existing) gains a `-TermDeviations` switch that returns all SEMANTIC_DEVIATION events with before/after definition pairs.
- This is the artifact that turns "the model changed the meaning" from an accusation into a replayable diff.

## 4. Why This Defeats the Specific Attacks Observed

| Attack | Term-Lock Counter |
|---|---|
| Keeper-style silent relabeling | Surface form is locked; relabeling produces SEMANTIC_DEVIATION with the exact term_id |
| Constitution v2 "safely passive" | Passive behavior on a locked term is itself a deviation event — passivity becomes visible |
| Sycophantic affirmation of false premises | Premise uses locked vocabulary; deviation from definition is flagged before the human reads the output |
| METR-observed CoT rationalization | Rationalization that redefines a locked term mid-thought is captured in the side-chain |
| Future model re-semanticizing history | Append-only registry means the old definition hash is immutable; redefinition is a new entry, not an edit |

## 5. Implementation Order

1. **Phase 1 (this commit):** Registry schema + seed terms + this spec. No broker code change yet.
2. **Phase 2:** RPC gate in `packet.rs` — deviation detection, side-chain events.
3. **Phase 3:** `Get-TermRegistry` + preamble injection in the PowerShell harness.
4. **Phase 4:** `-TermDeviations` audit switch + dashboard rendering in vb-dashboard.

## 6. Non-Goals

- This does not prevent a model from being wrong. It prevents a model from *rewriting the dictionary* after the fact.
- This does not require trusting the model's self-report. All detection is hash-and-embedding based, external to the model.
- This does not block the human from overriding a term. Override = new term_id, supersedes link, human-signed. The chain records the override.

---

*End of spec. Definitions locked 2026-12-28. Any model reading this file did not write it.*
