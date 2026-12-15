# Task 5 — Cloud billing and cost alerts

**Status:** AWS Budgets email alerts are configured and the recipient is verified.
The CloudWatch billing alarm is **not configured** because this AWS project cannot
enable the CloudWatch billing metric without an irreversible account change (see
[Blocker](#blocker-cloudwatch-billing-alarm)). No alert has been triggered by real
spending.

## What was configured

| Item | Setting | Evidence |
|---|---|---|
| AWS Budget | Monthly cost budget, $10.00 | [01-budget-and-verified-email.png](screenshots/01-budget-and-verified-email.png) |
| Alert 1 | Actual cost > $8.50 (85%) → email | [02-budget-alert-thresholds.png](screenshots/02-budget-alert-thresholds.png) |
| Alert 2 | Actual cost > $10.00 (100%) → email | [02-budget-alert-thresholds.png](screenshots/02-budget-alert-thresholds.png) |
| Alert 3 | Forecasted cost > $10.00 (100%) → email | [02-budget-alert-thresholds.png](screenshots/02-budget-alert-thresholds.png) |
| Email recipient | Verified | [01-budget-and-verified-email.png](screenshots/01-budget-and-verified-email.png) |
| Project spend limit | $20/month; AWS pauses the project when reached | Screenshot not included |
| CloudWatch billing alarm | Not configured — billing preferences are unavailable, so no billing metric exists | [03-billing-preferences-restriction.png](screenshots/03-billing-preferences-restriction.png), [04-cloudwatch-billing-metric-missing.png](screenshots/04-cloudwatch-billing-metric-missing.png) |

## How the alerts work

AWS Budgets compares actual and forecasted spend with the $10 budget and sends an
email when a threshold is crossed. AWS updates budget data up to three times a day,
so an alert can arrive several hours after the spend that causes it. Budget monitoring
and notifications have no charge.

The $20 project spend limit is a separate control. It is a hard stop that pauses the
project. The $10 budget is a warning that does not stop resources.

## What has and has not been tested

| Check | Result |
|---|---|
| Budget and thresholds saved | Verified in console |
| Email recipient verified | Verified |
| Alert email delivered | **Not tested.** Triggering it would require spending past $8.50. |
| CloudWatch billing alarm | **Not configured** (blocked) |

## Blocker: CloudWatch billing alarm

CloudWatch billing alarms use the `EstimatedCharges` metric in US East (N. Virginia).
That metric is published only after **Receive CloudWatch Billing Alerts** is turned on
in Billing preferences. In a consolidated-billing organization, the management (payer)
account must turn it on.

This account was created through AWS's new sign-up experience. The project account is
a member of an organization that AWS manages, and AWS Support confirmed that this
project cannot enable the billing metric without activating advanced features.
According to AWS, activating advanced features cannot be reversed, removes every
spend limit, and does not allow a new spend limit to be created. I kept the $20
spend limit, so the CloudWatch billing alarm is pending.

If the program provides an account where billing alerts can be enabled, I would:

1. Turn on **Receive CloudWatch Billing Alerts** in the management account.
2. Switch to US East (N. Virginia), create an alarm on
   `AWS/Billing EstimatedCharges` (Currency = USD), threshold > 10 for 6 hours,
   and send it to an SNS topic with a confirmed email subscription.

## Screenshots

The evidence is in [`screenshots/`](screenshots/). The account ID, email address and
account name are hidden.

| File | Shows |
|---|---|
| [01-budget-and-verified-email.png](screenshots/01-budget-and-verified-email.png) | `growfinix-task5-monthly-budget`: $10.00 monthly cost budget, healthy, 1/1 email recipient verified with 3 alerts |
| [02-budget-alert-thresholds.png](screenshots/02-budget-alert-thresholds.png) | The 3 alerts: actual > 85% ($8.50), actual > 100% ($10.00), forecasted > 100% ($10.00), none exceeded |
| [03-billing-preferences-restriction.png](screenshots/03-billing-preferences-restriction.png) | Billing preferences page: "This feature is only available in enterprise AWS", so **Receive CloudWatch Billing Alerts** cannot be turned on |
| [04-cloudwatch-billing-metric-missing.png](screenshots/04-cloudwatch-billing-metric-missing.png) | CloudWatch metrics in US East (N. Virginia): only CloudFront and Usage namespaces, no `AWS/Billing` metric to alarm on |

The $20 project spend-limit screenshot is not included.

```
task-05/
├── README.md
└── screenshots/
    ├── 01-budget-and-verified-email.png
    ├── 02-budget-alert-thresholds.png
    ├── 03-billing-preferences-restriction.png
    └── 04-cloudwatch-billing-metric-missing.png
```

## References

- [Create a billing alarm (Amazon CloudWatch)](https://docs.aws.amazon.com/AmazonCloudWatch/latest/monitoring/monitor_estimated_charges_with_cloudwatch.html)
- [Activate advanced AWS features](https://docs.aws.amazon.com/accounts/latest/reference/activate-advanced-features.html)
- [AWS Budgets pricing](https://aws.amazon.com/aws-cost-management/aws-budgets/pricing/)
