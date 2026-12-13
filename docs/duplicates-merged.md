# Questions removed as duplicates, and where each one went

Every item below was removed from the bank on 2026-12-13 as a near-duplicate, with
its full text kept here. Nothing is deleted without a trace: if a merge turns out
wrong, the question can be put back from this file rather than rewritten.

Bank before: 1107. Bank after: 1092. Removed: 15.

The list came from `dart run tool/dup_scan.dart`, which prints every pair the
near-duplicate gate would fail on, with both stems and both correct answers. It was
read pair by pair rather than merged on the number. A pair counts only when the
wording is nearly the same AND the two correct answers say the same thing, because
without the answer test the measure flags "What is Amazon EC2?" against "What is
Amazon ECR?" at a character ratio of 0.94, and those are two different services.
Nothing was removed for sharing a shape with a different fact. Where one fact was
asked three times, two went and the richest wording stayed.

| removed | kept | reason | the question as it was |
| --- | --- | --- | --- |
| `aw-s-0148` | `aw-s-071` | same question, same answer, worded differently | Under the shared responsibility model, who patches the guest operating system of an EC2 instance? |
| `aw-b-0137` | `aw-b-061` | same question, same answer, worded differently | Which tool estimates the monthly cost of a planned architecture before deployment? |
| `aw-s-0155` | `aw-s-082` | same question, same answer, worded differently | Which service discovers and protects sensitive data such as personal information in S3? |
| `aw-s-010` | `aw-s-068` | same question, same answer, worded differently | Which service records API calls made in your account for auditing? |
| `aw-s-074` | `aw-s-068` | same question, same answer, worded differently | Which service records API calls made in an AWS account for auditing? |
| `aw-c-037` | `aw-c-003` | same question, same answer, worded differently | What is an Availability Zone? |
| `aw-c-072` | `aw-c-003` | same question, same answer, worded differently | What is an AWS Availability Zone? |
| `aw-v-0228` | `aw-v-070` | same question, same answer, worded differently | Which service converts text to lifelike speech? |
| `aw-s-065` | `aw-s-077` | same question, same answer, worded differently | Which IAM policy element defines whether the statement allows or denies access? |
| `aw-v-095` | `aw-v-080` | same question, same answer, worded differently | Which service provides a fully managed NoSQL key-value database? |
| `aw-s-0249` | `aw-s-0182` | same question, same answer, worded differently | Which statement about penetration testing on AWS is correct? |
| `aw-v-009` | `aw-v-097` | same question, same answer, worded differently | Which service decouples components with message queues? |
| `aw-s-0238` | `aw-s-0195` | same question, same answer, worded differently | Which practice secures instance metadata against SSRF? |
| `aw-c-034` | `aw-c-075` | same question, same answer, worded differently | Which Well-Architected pillar focuses on recovering from failure and meeting demand? |
| `aw-v-050` | `aw-v-016` | same question, same answer, worded differently | What does AWS CloudFormation provide? |

## What the gate does not see

A paraphrase in genuinely different words, and a rewording whose two answers are
phrased differently. The sibling app's audit records the pair that proves it. Only
a reading finds those, which is why the gate prints the pairs instead of a count.
