# Aural discovery algorithm

Version 1.2.0. Groq `openai/gpt-oss-120b` for reasoning, AI Horde for images, and a local `algorithm.txt` manifest. The 120B model trades first-token latency for reasoning quality, so every stage is budgeted for a cold path under 4.5 s and every Groq call states its `reasoning_effort`.

## 1. Stage pseudocode

### Stage A — parse and taste vector

```
json_schema taste_vector
reasoning_effort = "low"            # medium only when the request is ambiguous
tokens <= 2048; timeout 4.5s; stream first token

parse_taste(user_request, recent_history):
    key = hash(user_request, recent_history)
    if cache[key] and not expired(1 day): return cache[key]
    if circuit_open(): return last_cached_vector or defaults
    content = groq(model, effort="low", schema="taste_vector",
                   system=TASTE_SYSTEM, user=compress(recent_history, 24 items))
    vector = decode(content)
    cache[key] = vector
    return vector
```

### Stage B — batched candidate pre-filter

```
json_schema batch_score
reasoning_effort = "low"
tokens <= 1024; timeout 4.5s

score_candidates(vector, candidates[15..25]):
    if circuit_open(): return metadata_rank(candidates, vector)
    content = groq(model, effort="low", schema="batch_score",
                   system=BATCH_SYSTEM, user=candidate_summaries + seed_titles)
    scores = decode(content)
    return candidates.map:
        relevance = scores.video_id.relevance or 0.5
        score = 0.5 * relevance
              + 0.3 * metadata_distance(candidate, vector)
              + 0.2 * popularity(candidate)
    sort descending
```

### Stage C — visual asset orchestration

```
json_schema visual_brief
reasoning_effort = "low"
tokens <= 512; timeout 2.5s

visuals(top_tracks[3..5]):
    brief = groq(model, effort="low", schema="visual_brief", user=titles)
    seed = fnv1a(track_ids) % 2^31          # deterministic
    job = horde_post("/generate/async", prompt=brief, seed=seed, models=["stable_diffusion"], nsfw=false)
    delay = 2s
    for attempt in 1...10:
        check = horde_get("/generate/check/{job}")
        if check.done: return horde_get("/generate/status/{job}").generations[0].img
        if check.queue_position > 50: return cached_asset
        sleep(delay); delay = min(delay * 2, 30s)
    return cached_asset
```

### Stage D — feedback loop

```
json_schema feedback_delta
reasoning_effort = "medium"

record(event):                                 # play, replay, skip, like
    pending.append(event)
    magnitude += skip ? 0.1 : like ? 0.15 : 0.05
    if magnitude > 0.3 or pending.count >= 5: needs_refresh = true

apply_if_needed(vector):
    if not needs_refresh: return vector
    delta = groq(model, effort="medium", schema="feedback_delta",
                 user=vector.summary + pending events)
    for entry in delta.taste_delta:
        if dimension in {valence, arousal, energy, tempo, genre:<name>}:
            vector[dimension] += direction == "decrease" ? -magnitude : +magnitude
    persist_manifest("feedback delta applied")
    return vector
```

### Stage E — local algorithm record

```
write_manifest(reason):
    existing = read_manifest()
    if missing or corrupt:
        changelog = ["regenerated for version 1.2.0"]
    else if existing.manifest_version != MANIFEST_VERSION:
        changelog = ["upgraded to version 1.2.0"]
    else:
        changelog = existing.changelog[-9:] + [now + " — " + reason]

    text = render(manifest fields + stages + weights + cache + fallback + horde policy + changelog)
    temp = ApplicationSupport/algorithm.txt.tmp
    write(temp, text, atomic)
    replace_or_move(temp, ApplicationSupport/algorithm.txt)
```

The manifest is rendered as plain text, never uploaded, and holds no keys, prompts, personal data or audio.

## 2. JSON Schemas

### taste_vector

```json
{
  "type": "object",
  "additionalProperties": false,
  "required": ["genres", "valence", "arousal", "tempo_min", "tempo_max", "instrumentation", "exclusions"],
  "properties": {
    "genres": { "type": "object", "additionalProperties": { "type": "number" } },
    "valence": { "type": "number" },
    "arousal": { "type": "number" },
    "tempo_min": { "type": "integer" },
    "tempo_max": { "type": "integer" },
    "instrumentation": { "type": "array", "items": { "type": "string" } },
    "exclusions": { "type": "array", "items": { "type": "string" } }
  }
}
```

### batch_score (request shape + response)

```json
{
  "candidates": [
    { "video_id": "hhE7QMXRE1g", "title": "New Soul", "artist": "Yael Naim", "duration": 221 }
  ],
  "response": {
    "type": "object",
    "additionalProperties": false,
    "required": ["results"],
    "properties": {
      "results": {
        "type": "array",
        "items": {
          "type": "object",
          "additionalProperties": false,
          "required": ["video_id", "relevance", "rationale"],
          "properties": {
            "video_id": { "type": "string" },
            "relevance": { "type": "number" },
            "rationale": { "type": "string" }
          }
        }
      }
    }
  }
}
```

### feedback_delta

```json
{
  "type": "object",
  "additionalProperties": false,
  "required": ["taste_delta"],
  "properties": {
    "taste_delta": {
      "type": "array",
      "items": {
        "type": "object",
        "additionalProperties": false,
        "required": ["dimension", "direction", "magnitude", "reason"],
        "properties": {
          "dimension": { "type": "string" },
          "direction": { "type": "string", "enum": ["increase", "decrease"] },
          "magnitude": { "type": "number" },
          "reason": { "type": "string" }
        }
      }
    }
  }
}
```

## 3. Sample algorithm.txt

```text
AURAL DISCOVERY ALGORITHM
Local only. Never uploaded. Contains no keys, no personal data, no prompts.

manifest_version: 3
algorithm_version: 1.2.0
last_updated: 2026-01-14T09:12:41Z
model: openai/gpt-oss-120b (131K context, JSON Schema Mode, tool use)

STAGES
- parse_taste_vector
  provider: Groq openai/gpt-oss-120b
  reasoning_effort: low|medium
  json_schema: taste_vector
  token_cap: 2048
- batch_candidate_score
  provider: Groq openai/gpt-oss-120b
  reasoning_effort: low
  json_schema: batch_score
  token_cap: 1024
- visual_brief
  provider: Groq openai/gpt-oss-120b
  reasoning_effort: low
  json_schema: visual_brief
  token_cap: 512
- visual_asset_job
  provider: AI Horde images
  reasoning_effort: n/a
  json_schema: horde_job
- feedback_delta
  provider: Groq openai/gpt-oss-120b
  reasoning_effort: medium
  json_schema: feedback_delta
  token_cap: 512

SCORING
- score = 0.5 × groq_relevance + 0.3 × metadata_distance + 0.2 × popularity

CACHING
- Taste vectors cached by seed hash, one day TTL.
- Stage B falls back to metadata ranking when Groq times out.
- Mood board images cached locally and reused when the queue is busy.
- Groq system and schema text is reused so prompt caching can hit.

FALLBACK
- Circuit breaks to the cached taste vector when Groq p95 exceeds 4s for ten minutes.
- Stage A and B time out at 4.5s; Stage C visual brief at 2.5s.
- AI Horde polls back off 2s, 4s, 8s, 16s, 30s, up to 10 attempts.

AI HORDE POLICY
- Visual jobs only; audio jobs are never submitted.
- Deterministic seed derived from the track IDs in the brief.
- Image model set to stable_diffusion, 512x512, 20 steps, nsfw false.
- Jobs abort when the queue position passes 50.
- A cached mood board is served whenever a job fails.

CHANGELOG
- 2026-01-14T09:12:41Z — mix refreshed with 20 songs
- 2026-01-13T21:04:10Z — feedback delta applied
```

## 4. Failure-mode matrix

| # | Scenario | Detection | Response | User sees |
|---|----------|-----------|----------|-----------|
| 1 | Groq slow (p95 > 4s) | Rolling latency window | Open circuit for 10 min, use cached taste vector, metadata ranking | Mix built from cached taste; a quiet note that the AI is resting |
| 2 | Groq stage A JSON invalid | Decode failure | One retry at `low`, then cached/default vector | Mix still loads |
| 3 | Stage B timeout or 429 | Request timeout or status | Metadata-only ranking (0.3 and 0.2 weights) | Mix ordered by metadata |
| 4 | AI Horde key missing | No key in the key chain | Skip Stage C, keep cached mood board | Existing mood board shown |
| 5 | AI Horde queue saturated | `queue_position > 50` | Abort job, serve cached asset | Cached mood board |
| 6 | algorithm.txt write fails | File error on temp write or replace | Keep in-memory manifest, retry on next launch | Manifest view still shows the text |
| 7 | algorithm.txt corrupt or truncated | File missing header or `manifest_version` | Regenerate from built-in defaults, changelog notes regeneration | Fresh manifest |
| 8 | algorithm.txt version change | Stored manifest_version below current | Overwrite with defaults, changelog notes the upgrade | Fresh manifest |
| 9 | Invidious search empty | No candidates | Keep the previous mix, keep the last reason | Previous mix remains |



## v1.3 improvements (implemented)

- **Seeds** — taste seeds now score each song as `2 × play count + listening minutes / 1.5`, so partially heard plays no longer dominate, and add up to three artist-affinity lines ("often listens to X") computed from plays plus listening time.
- **Candidate quality** — the mix drops uploads shorter than 45 seconds (clips, shorts) and longer than 15 minutes (mixes, podcasts) before scoring.
- **Novelty** — the last ~240 served videos are remembered; on refresh, songs the mix hasn't served before are preferred and repeats only fill the remainder.
- **Diversity** — the final mix caps each artist at three songs so a single artist can't flood the feed.
- `algorithm.txt` manifest version bumped to 4 with the new caching rules; regenerates on next launch.
