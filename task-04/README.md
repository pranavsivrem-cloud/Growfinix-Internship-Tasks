# Task 4 — Linux web server in a custom AWS VPC

The CloudFormation template defines a VPC, one public subnet, an internet
gateway, a public route, a security group, and a single Amazon Linux 2023
`t3.micro` instance. TCP ports 80 and 443 accept public IPv4 traffic. Port 22
accepts traffic only from the administrator's IPv4 address with a `/32` suffix.

## Deployment and checks

Deploy the template in Sydney (`ap-southeast-2`) using an existing EC2 key pair
in that Region. Supply the administrator's current public IPv4 address as
`AdminCidr`. The EC2 instance, disk, and public IPv4 can incur charges.

After the stack is created, allow time for the instance to install Apache.
Use the stack's `PublicIp` output as `PUBLIC_IP` in the commands below:

```bash
curl --fail http://PUBLIC_IP/
curl --fail --insecure https://PUBLIC_IP/
ssh -i YOUR_KEY.pem ec2-user@PUBLIC_IP
```

The lab uses a self-signed certificate. The second check verifies the HTTPS
listener for this demo and skips certificate validation. A browser will
flag the certificate as untrusted.

Capture the security group's inbound rules and the test results for the
submission. Remove the stack after collecting evidence if the demo server
is no longer needed.

The `growfinix-task4` stack reached `CREATE_COMPLETE` in Sydney. The deployment screenshot shows the Growfinix Task 4 page loaded over HTTP. Live HTTPS and SSH checks remain unverified.
