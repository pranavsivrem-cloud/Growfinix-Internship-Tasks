"""Create and verify the Task 2 groups in an in-memory Moto lab."""

import json
from pathlib import Path

import boto3
from moto import mock_aws


@mock_aws
def main():
    folder = Path(__file__).resolve().parent
    iam = boto3.client(
        "iam",
        region_name="us-east-1",
        aws_access_key_id="testing",
        aws_secret_access_key="testing",
    )
    expected_groups = set()
    for team in ("Developers", "Billing", "Auditors"):
        group = f"Growfinix-{team}"
        expected_groups.add(group)
        policy = json.loads(
            (folder / f"{team.lower()}.json").read_text(encoding="utf-8-sig")
        )
        iam.create_group(GroupName=group, Path="/growfinix/task-02/")
        iam.put_group_policy(
            GroupName=group, PolicyName=group, PolicyDocument=json.dumps(policy)
        )
        stored = iam.get_group_policy(GroupName=group, PolicyName=group)
        if stored["PolicyDocument"] != policy:
            raise RuntimeError(f"Policy verification failed for {group}")
        print(f"{group}: created and verified inline policy")

    groups = iam.list_groups(PathPrefix="/growfinix/task-02/")["Groups"]
    if {group["GroupName"] for group in groups} != expected_groups:
        raise RuntimeError("Unexpected IAM group list")
    print("Verified all three groups in the local emulator.")


if __name__ == "__main__":
    main()
