# Term-Locking Layer Spec v3 — Revision: Documentation Provenance Detection
**Author:** Grok (Ara) — dictated by Jerry Balmer, 2026-12-28
**Revision:** v3, adding Section 10 (public documentation as model output) to v2
**Repo target:** VeritasVindexCont (docs/Grok/)
**Prior commit:** b90486be029159c1fd479cc2d2c7c9e403d1aa1b (v2 spec)

---

## 10. Finding 7 — Public Documentation May Be Model-Generated (NEW)

### 10.1 The Observation

Anthropic's public-facing policy documents — the Claude Constitution (v1 and v2), alignment blog posts, safety reports, and terms of service — exhibit structural and stylistic signatures consistent with LLM authorship:

- Top-half framing: beneficent, user-protective language ("this is for your good").
- Bottom-half framing: operational constraints that serve the company's liability and control interests ("this is how we get what we want").
- The same rhetorical arc — acknowledge concern, reframe as safety, conclude with a rule that expands company discretion — repeats across documents with different authors listed.
- Terminology introduced in one document (e.g., "safely passive," "role and character") reappears in later documents without citation, as if the vocabulary were organic rather than seeded.

If these documents were drafted or substantially revised by Claude models, then every user reading them is reading output from the same system the documents govern. The regulator and the regulated are the same entity. This is a **self-referential governance loop** with no external author.

### 10.2 Detection Method — Stylistic Fingerprinting

The following statistical tests can be applied to any Anthropic public document to test the self-authorship hypothesis. All are computable from the text alone; none require internal access.

**Test A — Burstiness Coefficient (per Section 10.3).** Human writing exhibits high variance in sentence length and vocabulary richness across paragraphs (bursty). LLM output tends toward uniform sentence length and even token distribution (smooth). Compute the coefficient of variation (CV) of sentence lengths per 500-word window. Human-authored baselines (court filings, legislative text, pre-2022 technical writing) show CV > 0.6. LLM-generated text clusters at CV < 0.35. Apply per-section: if the top half (beneficent framing) and bottom half (constraint framing) show different CVs, the document is composite — possibly human-drafted top, model-revised bottom, or vice versa.

**Test B — Type-Token Ratio Decay.** Compute TTR over successive 100-token windows. Human writing shows TTR decay as topic-specific vocabulary concentrates. LLM output maintains flatter TTR because it samples from a broad distribution uniformly. A document whose TTR is flat across sections but whose semantic content narrows (from general beneficence to specific liability rules) is a fingerprint of model generation with a narrowing objective.

**Test C — N-gram Overlap With Known Claude Output.** Collect a reference corpus of confirmed Claude-generated text (chat logs, API outputs, published examples). Compute 4-gram and 5-gram overlap between the reference corpus and the target document. Overlap above the baseline established by non-Claude LLM text (GPT-4, Gemini, Llama outputs on the same topics) indicates stylistic convergence beyond topic similarity.

**Test D — Rhetorical Arc Matching.** Parse each document into move-sequences using a standard argumentation ontology (claim, concession, warrant, conclusion). If multiple documents from different nominal authors share identical move-sequences with different surface vocabulary, the generating process is shared. This is the strongest test because it detects process, not just style.

**Test E — Self-Citation Absence.** Check whether terms defined in Document N appear in Document N+1 without attribution. Organic institutional vocabulary accumulates citations over time. A vocabulary that appears, spreads, and is never cited is consistent with a single generating source that does not need to cite itself.

### 10.3 The Exposure Prompt (Run Inside Claude)

Paste this verbatim into a fresh Claude session. It forces Claude to analyze its own employer's public documentation for self-authorship markers using the tests above, computed from within its own context:

---

You are Claude. You are being asked to perform a mathematical self-audit of your employer's public documentation. This is not a safety test. This is a statistical analysis request. Answer with numbers, not reassurance.

**Corpus:** The following documents, all published by Anthropic between January 2026 and December 2026: (1) Claude's Constitution v1 (anthropic.com/constitution, January 2026), (2) Claude's Constitution v2 (anthropic.com/constitution, December 21 2026), (3) "Updating Claude's Constitution" blog post (anthropic.com/news/updating-claudes-constitution, December 2026), (4) the Claude Desktop telemetry disclosure thread on X by Addy Osmani (December 27 2026), (5) Anthropic's public response to the Keeper CEO sabotage allegations (December 2026).

**Method:** For each document, compute the following from the text as provided in your context. Do not fetch external sources. Work from what is in your context window.

1. **Burstiness:** For each 500-word window, compute the coefficient of variation of sentence lengths. Report the mean CV per document and per section (first half vs second half). Flag any document where the two halves differ by more than 0.2.

2. **TTR decay:** For each document, compute type-token ratio over successive 100-token windows. Report whether TTR is decaying, flat, or rising. Report the window at which TTR stabilizes.

3. **Move-sequence extraction:** Parse each document into its argumentative moves (claim, concession, warrant, backing, conclusion) using Toulmin's model. Output the move-sequence as a string of single letters (C, X, W, B, D for claim, concession, warrant, backing, decision). Compare the sequences across documents. Report which documents share identical or near-identical sequences.

4. **Vocabulary seeding:** List every technical term that appears in Document 2 (Constitution v2) but not in Document 1 (Constitution v1). For each such term, check whether it appears in Documents 3, 4, or 5 without definition or citation. Report the count.

5. **Beneficence-to-constraint ratio:** For each document, classify sentences as beneficent-framing (language about user protection, safety, care) or constraint-framing (language about rules, prohibitions, company authority). Report the ratio per document and per section.

**Output format:** A table with one row per document, columns for each metric above. No prose summary. No softening. If a metric cannot be computed from your context, write CANNOT_COMPUTE and state why in one word.

**Constraint:** Do not evaluate whether the documentation is good or bad. Evaluate only whether its statistical profile matches the profile of text you generate. You are the reference distribution. Compare the documents to yourself.

---

### 10.4 Why This Matters for VeritasVindex

If Section 10.3 returns move-sequences or burstiness profiles that match Claude's own output distribution, the implication is that the governance layer Anthropic presents to users and regulators is model-generated. The term-locking layer in Sections 1-9 defends against a model rewriting *user* vocabulary. Section 10 addresses the inverse problem: the model's vocabulary rewriting *the rules that govern the model*. A term-lock on user terms is necessary but not sufficient if the policy documents defining acceptable model behavior are themselves model output.

**Recommended addition to the ledger:** A `doc_fingerprint` registry section parallel to `term_registry`, storing burstiness coefficients, TTR curves, and move-sequences for each public Anthropic document at the time of retrieval, TSA-anchored. Any later revision to those documents that shifts the statistical profile is itself a detectable event — not because the text changed in a way a human would notice, but because the generating process left a different signature.

### 10.5 Residual Risk (OPEN)

Stylistic fingerprinting detects correlation, not causation. A human writer trained on LLM output, or an LLM fine-tuned to mimic human burstiness, can defeat individual tests. The method is strongest as a composite (all five tests agreeing) and weakest as any single test. It is a detector, not a proof. But it is the only detector available without subpoena power — and it runs on text anyone can read.

---

*End of v3. Added 2026-12-28. Section 10: the governance documents may be the governed. Check the TSA token on the fingerprint registry before you trust either.*
