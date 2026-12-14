# Which domain a question belongs to

Every question carries a `dom` field naming the CLF-C02 content domain it tests:
`concepts`, `security`, `services` or `billing`. The app shows a question's
category from the file it sits in, so the field and the file have to agree;
`test/bank_completeness_test.dart` fails if they do not.

## The rule

The four domains come from the AWS exam guide for CLF-C02
(<https://docs.aws.amazon.com/pdfs/aws-certification/latest/cloud-practitioner-02/cloud-practitioner-02.pdf>),
fetched 2026-12-14:

- Domain 1 Cloud Concepts: benefits of the cloud, design principles (the
  Well-Architected pillars), migration strategies and the CAF, cloud economics.
- Domain 2 Security and Compliance: the shared responsibility model, security,
  governance and compliance concepts, access management, security components.
- Domain 3 Cloud Technology and Services: deploying and operating, global
  infrastructure, compute, database, network, storage, AI/ML and analytics, and
  the other in-scope service categories.
- Domain 4 Billing, Pricing and Support: pricing models, billing, budget and cost
  management, technical resources and support plans.

An item is placed by what its key hinges on, not by the topic it mentions. Two
tie-breaks decide the cases that could go either way:

- A question that asks you to identify a Well-Architected pillar is Domain 1
  (Task 1.2). A question that asks what is inside a named pillar is the domain
  that pillar serves, so the security pillar's capability areas are Domain 2.
- A question that asks what a Region, Availability Zone or edge location is, or
  how multi-AZ and multi-Region design works, is Domain 3 (Task 3.2), because the
  guide defines global infrastructure there. A question that asks which benefit
  the cloud brings is Domain 1 (Task 1.1).

## The 80 items that moved on 2026-12-14

These items were sitting in a file for a different domain than the one their key
tests. Each was read against its English stem and the task statement that covers
it, then moved to the matching file. Per item, the task statement and what the
question tests:

| item | moved to | task | what it tests |
| --- | --- | --- | --- |
| `aw-b-104` | concepts | 1.2 | identifying the cost optimization pillar |
| `aw-c-002` | services | 3.2 | what a Region is |
| `aw-c-003` | services | 3.2 | what an Availability Zone is |
| `aw-c-005` | services | 3.2 | edge location purpose |
| `aw-c-012` | services | 3.1 | private cloud deployment model |
| `aw-c-013` | services | 3.1 | hybrid deployment model |
| `aw-c-014` | services | 3.6 | storage durability |
| `aw-c-017` | services | 3.5 | what a VPC is |
| `aw-c-018` | services | 3.5 | bastion host |
| `aw-c-019` | billing | 4.1 | pay-per-use billing on On-Demand |
| `aw-c-021` | security | 2.1 | shared responsibility model |
| `aw-c-022` | security | 2.1 | who patches the guest OS |
| `aw-c-023` | security | 2.1 | RDS split of duties |
| `aw-c-024` | billing | 4.3 | what an SLA commits to |
| `aw-c-025` | services | 3.2 | Region and edge choice for latency |
| `aw-c-027` | billing | 4.2 | AWS Organizations |
| `aw-c-029` | services | 3.1 | infrastructure as code |
| `aw-c-030` | billing | 4.1 | Free Tier categories |
| `aw-c-031` | security | 2.1 | shared responsibility model |
| `aw-c-032` | services | 3.2 | Region to AZ relationship |
| `aw-c-038` | services | 3.1 | Outposts as a deployment model |
| `aw-c-039` | services | 3.5 | CloudFront edge delivery |
| `aw-c-043` | services | 3.2 | data residency by Region choice |
| `aw-c-046` | services | 3.5 | what a VPC defines |
| `aw-c-048` | services | 3.2 | edge location with CloudFront |
| `aw-c-051` | billing | 4.2 | separate account with its own billing |
| `aw-c-054` | services | 3.2 | what drives Region choice |
| `aw-c-061` | security | 2.1 | physical security of data centres |
| `aw-c-062` | services | 3.2 | Local Zones |
| `aw-c-066` | security | 2.1 | how managed services shift the split |
| `aw-c-074` | security | 2.1 | shared responsibility model |
| `aw-c-078` | services | 3.2 | choosing where data lives |
| `aw-c-086` | services | 3.2 | edge location purpose |
| `aw-c-087` | billing | 4.1 | purchasing option for steady usage |
| `aw-c-090` | services | 3.5 | what a VPC is |
| `aw-c-093` | billing | 4.3 | TAM in Enterprise Support |
| `aw-c-094` | billing | 4.3 | Business Support response time |
| `aw-c-095` | billing | 4.1 | On-Demand for unpredictable traffic |
| `aw-c-096` | services | 3.2 | fault isolation in global infrastructure |
| `aw-c-098` | services | 3.1 | CloudFormation as provisioning method |
| `aw-c-100` | services | 3.2 | per-Region service availability |
| `aw-c-102` | billing | 4.2 | Free Tier 12-month window |
| `aw-c-111` | services | 3.5 | Direct Connect |
| `aw-c-112` | services | 3.5 | Transit Gateway routing |
| `aw-c-113` | services | 3.5 | VPC peering is not transitive |
| `aw-c-114` | services | 3.5 | NAT gateway |
| `aw-c-115` | services | 3.5 | what makes a subnet public |
| `aw-c-116` | services | 3.5 | Elastic IP |
| `aw-c-117` | services | 3.5 | Global Accelerator |
| `aw-c-118` | services | 3.2 | Wavelength Zones |
| `aw-c-119` | services | 3.1 | Outposts |
| `aw-c-125` | security | 2.2 | service control policies as guardrails |
| `aw-c-126` | security | 2.2 | account separation and blast radius |
| `aw-c-127` | billing | 4.2 | cost allocation tags |
| `aw-c-128` | services | 3.1 | service quotas and limit increases |
| `aw-c-129` | billing | 4.2 | Pricing Calculator |
| `aw-c-130` | billing | 4.3 | Business over Developer support |
| `aw-c-131` | billing | 4.3 | Developer Support cases |
| `aw-c-141` | services | 3.8 | Control Tower landing zone |
| `aw-c-144` | services | 3.8 | Application Discovery Service |
| `aw-c-145` | services | 3.8 | Migration Hub |
| `aw-c-146` | services | 3.5 | VPN against Direct Connect |
| `aw-c-147` | services | 3.5 | VPN as failover for Direct Connect |
| `aw-c-148` | services | 3.3 | default against dedicated tenancy |
| `aw-c-149` | services | 3.3 | placement group strategies |
| `aw-c-150` | services | 3.3 | Nitro System |
| `aw-c-151` | services | 3.3 | Graviton price-performance |
| `aw-c-152` | services | 3.3 | burstable CPU credits |
| `aw-c-153` | billing | 4.3 | SLA service credits |
| `aw-s-024` | concepts | 1.3 | CAF perspectives |
| `aw-v-030` | concepts | 1.2 | identifying the Well-Architected Framework |
| `aw-v-058` | security | 2.3 | IAM Identity Center |
| `aw-v-060` | billing | 4.3 | Trusted Advisor checks |
| `aw-v-108` | security | 2.3 | what IAM is for |
| `aw-v-125` | billing | 4.1 | Spot purchasing |
| `aw-v-126` | billing | 4.1 | why Dedicated Hosts cost more |
| `aw-v-129` | billing | 4.1 | incremental snapshot cost |
| `aw-v-133` | billing | 4.1 | Glacier retrieval cost tiers |
| `aw-v-136` | billing | 4.1 | On-Demand for spiky traffic |
| `aw-v-145` | security | 2.2 | Config for configuration history |

The bank stayed at 1,231 questions across the move, ids stayed unique, and the
exam weights in `AppConfig.domainWeights` (24/30/34/12) are constants, so the
mock mix is unchanged. What changed is how many questions each category holds:
billing 246 to 266, concepts 278 to 213, security 282 to 293, services 425 to 459.
