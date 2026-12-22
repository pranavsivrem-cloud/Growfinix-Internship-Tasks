# Task 2 — AWS IAM permissions

[Watch the 54-second results video](Growfinix-Task-2-LinkedIn.mp4), or the [earlier 27-second demo](Growfinix-Task-2-Demo.mp4).

**Status:** The three policies work on live IAM roles, and all 15 role checks matched the table below. The IAM groups the task asks for were **not created**, because [AWS blocks them in this account](#group-creation-result). The [roles stand in for the groups](#roles-standing-in-for-the-groups).

The policies are written for an isolated mock company lab.

| Action | Developers | Billing | Auditors |
|---|---|---|---|
| Launch a Sydney t3.micro test instance | Allow | Deny | Deny |
| Read invoices | Deny | Allow | Deny |
| Describe Sydney security groups | Allow | Deny | Allow |
| Change security group rules | Deny | Deny | Deny |

Test each file on its own in the IAM Policy Simulator in Custom mode. For EC2 read tests, set `aws:RequestedRegion` to `ap-southeast-2`. For a launch test, provide matching Sydney instance and supporting resource ARNs and set the instance type context to `t3.micro`. Repeat with a different instance type to check the restriction. Use `invoicing:ListInvoiceSummaries` and `invoicing:GetInvoicePDF` for invoice tests. Deny means implicit deny when the policy is evaluated on its own.

Before attaching the drafts in a real lab, narrow the developer launch inputs to the approved AMI, subnet, security group, key pair, and account. Verify effective permissions with each test identity, including any permissions the account grants through other policies. Console billing access may require separate account settings and console-specific permissions.

[AWS Policy Simulator](https://docs.aws.amazon.com/IAM/latest/UserGuide/policies_policy-simulator-how-to.html)

## Results observed in AWS CloudShell

| Policy | Action | Decision |
|---|---|---|
| Billing | invoicing:ListInvoiceSummaries | allowed |
| Billing | ec2:RunInstances | implicitDeny |
| Auditors | ec2:DescribeSecurityGroups | allowed |
| Auditors | ec2:AuthorizeSecurityGroupIngress | implicitDeny |
| Auditors | invoicing:ListInvoiceSummaries | implicitDeny |
| Developers | ec2:RunInstances for Sydney t3.micro with supporting resources | allowed |
| Developers | ec2:RunInstances for Sydney t3.large with the same supporting resources | implicitDeny |
| Developers | invoicing:ListInvoiceSummaries | implicitDeny |

The [Developer launch verification script](verify-developer-launch.sh) evaluated example Sydney ARNs for the instance, AMI, subnet, security group, network interface, volume, and key pair. The simulator allowed all seven resources for `t3.micro` and denied the overall launch for `t3.large` because the instance ARN failed the instance-type condition. The simulation did not create servers or grant users access.

## Group creation result

The task asks for three IAM groups. On 22 December 2026 the [groups template](iam-groups.template.json) was deployed from CloudShell in Sydney. CloudFormation rolled the stack back and no groups were created.

| Item | Result |
|---|---|
| Denied action | `iam:CreateGroup`, reported for `Growfinix-Billing` |
| Reason given by AWS | Explicit deny in a service control policy |
| Other two groups | Cancelled by CloudFormation after the first failure |

A service control policy sets limits for a whole AWS account, and an explicit deny in one overrides any permission inside the account. This account uses the newer AWS sign-up, where [AWS manages those policies](https://docs.aws.amazon.com/accounts/latest/reference/sign-up-for-aws.html). The template needs an account that permits group creation.

## Roles standing in for the groups

The [roles template](iam-roles.template.json) puts the same three policies on three IAM roles. These are not the IAM groups the task asked for. A group gives its permissions to member users, while a role is assumed for a limited time. The roles are a way to test the policies with real AWS requests, because AWS documents that this account type can create roles for programmatic use.

### Results observed in AWS

The roles were deployed and assumed in Sydney on 22 December 2026.

![IAM console listing the Growfinix-Auditors, Growfinix-Billing and Growfinix-Developers roles](screenshots/iam-roles-console.png)

The account ID is covered. The last activity column was still empty, likely because IAM reports role use with a delay.

| Check | Developers | Billing | Auditors |
|---|---|---|---|
| Launch `t3.micro` (dry run) | Allowed | Denied | Denied |
| Launch `t3.large` (dry run) | Denied | Denied | Denied |
| Describe security groups | Allowed | Denied | Allowed |
| Open a port (dry run) | Denied | Denied | Denied |
| List invoices | Denied | Allowed | Denied |

AWS gave the same reason for every denial: no policy on the role allows the action. The account's own access passed all five checks, so the denials come from the role policies and not from an account-wide block.

All 15 role checks matched the expected results. The first run could not confirm the Billing invoice check because the script did not send a billing period. That was fixed, and the complete set passed on the second run.

From this folder in CloudShell:

```bash
bash test-roles.sh
bash test-roles.sh cleanup
```

The first command deploys the roles with an empty test network, assumes each role, and compares what it can do with the table at the top. Launch and firewall checks use `--dry-run`, so no server is created and no rule changes. It creates no users or long-term access keys. The second command deletes both Task 2 stacks.

## Run the local IAM demo

With Python and pip available, run these commands from the repository root:

```powershell
python -m pip install 'moto[iam]==5.2.7'
python task-02/demo_iam.py
```

The demo creates and lists all three groups, then verifies that each group has
the matching inline policy. It runs in memory with dummy credentials. The groups
exist only during the demo, and AWS CloudShell provides the permission simulation
results above.

## Deploy in an isolated AWS lab

[The CloudFormation template](iam-groups.template.json) contains three named IAM groups and their inline policies. It creates no users, access keys, or servers. It was tried in this account and AWS refused it, as described above.

Before deployment, review the lab scope and replace broad Developer launch resource patterns with the approved lab resources where possible. In a lab account that permits IAM group creation and inline group policies, create a CloudFormation stack from the template with the named IAM acknowledgement. Verify the groups and run permission checks with authorized test identities. Keep real billing access limited to the approved mock Billing identities.

[AWS CloudFormation IAM group reference](https://docs.aws.amazon.com/AWSCloudFormation/latest/TemplateReference/aws-resource-iam-group.html)
