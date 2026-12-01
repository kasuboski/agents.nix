---
name: classify
description: >
  Use Jev to classify CI failures, ask yes/no or multiple-choice questions about
  log excerpts, or make other bounded judgments about engineering text, such as
  routing an issue or checking whether a change needs a release note. Use when
  the answer should be a label or probability that a script or agent can act on.
compatibility: Requires the `jev` CLI and `TYPESAFE_API_KEY` for live TypeSafe API calls.
---

# Classify with Jev

Jev sends the question and input text to the TypeSafe API and returns a label or probability. Select a relevant excerpt, then remove credentials and unrelated sensitive data before submitting it. Use the result to guide your investigation and verify it against the source text before acting.

## Classify a CI failure

Capture the failing step in `ci-excerpt.log`. Offer an `other` choice for cases the options do not cover. JSON includes the selected `choice` and the probability for each option.

```sh
jev choice 'What kind of failure does this CI excerpt show?' \
  --state-file ci-excerpt.log \
  --option 'test=A test assertion or test setup failed' \
  --option 'build=Compilation, packaging, or dependency resolution failed' \
  --option 'infrastructure=The runner, network, or an external service failed' \
  --option 'other=The excerpt gives a different cause or too little evidence' \
  --output json
```

## Ask a yes/no question about a log

Pipe a relevant, redacted excerpt. `--field noul` prints the probability of yes on a scale from 0 to 1. A value near 0.5 indicates uncertainty.

```sh
sed -n '120,190p' redacted.log | jev noul \
  'Does this excerpt show a failure to download a dependency?' \
  --field noul
```

## Use a result in a script

Check whether a release note is needed using an example change summary. With `--fail-under`, exit 0 means the threshold was met and exit 10 means the answer fell below it. Handle API and usage errors separately. Add `--dry-run` to preview a request offline.

```sh
jev noul 'Does this change affect user-visible behavior?' \
  --state 'The export command now accepts CSV input.' \
  --fail-under 0.8
```
