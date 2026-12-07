# Task 3 — S3 media archiving

This project uses a private S3 bucket to store a sample video. An enabled lifecycle rule named `archive-videos-after-30-days` applies to the entire dedicated media bucket and transitions eligible current objects to S3 Glacier Deep Archive 30 days after creation. The rule has no expiration action.

## Setup

1. Create a general-purpose S3 bucket with Block Public Access enabled.
2. Upload a sample video larger than 128 KB to S3 Standard.
3. Under **Management**, create a lifecycle rule for the entire bucket.
4. Choose **Transition current versions of objects between storage classes**, select **S3 Glacier Deep Archive**, and enter **30** days.
5. Save the rule and confirm that its status is **Enabled**.

## Evidence

- [Enabled lifecycle rule](s3-lifecycle-enabled.png)
- [Captioned demo with instrumental music](Growfinix-Task-3-Demo-Music.mp4)

The console confirmed the configuration and Day 30 schedule. The actual storage class transition is pending.
