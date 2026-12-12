# Task 2 — AWS IAM permissions

[Watch the 27-second demo](Growfinix-Task-2-Demo.mp4).

These draft policies are for an isolated mock company lab. They have been checked for valid JSON. The CloudShell simulation results are recorded below. The current AWS project blocks live IAM group deployment.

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

[The CloudFormation template](iam-groups.template.json) contains three named IAM groups and their inline policies. It creates no users, access keys, or servers. The template was checked locally and has not been deployed.

Before deployment, review the lab scope and replace broad Developer launch resource patterns with the approved lab resources where possible. In a lab account that permits IAM group creation and inline group policies, create a CloudFormation stack from the template with the named IAM acknowledgement. Verify the groups and run permission checks with authorized test identities. Keep real billing access limited to the approved mock Billing identities.

[AWS CloudFormation IAM group reference](https://docs.aws.amazon.com/AWSCloudFormation/latest/TemplateReference/aws-resource-iam-group.html)
