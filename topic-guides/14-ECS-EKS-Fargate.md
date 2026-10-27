# Section 14: ECS, EKS & Fargate

## The idea

Before containers, shipping software was chaos. Your app worked on your laptop, then exploded on the server because the server had a different Python version, a missing library, a different OS. The dreaded phrase: **"but it works on my machine!"**

Containers fix this the same way shipping containers fixed global trade. Before standardized steel boxes, dock workers hand-loaded barrels, crates, and sacks — slow, fragile, different for every ship. Then someone said: *put everything in an identical steel box, and every crane, ship, and truck in the world handles it the same way.* A software container packages your **application and its user-space dependencies** (runtime, libraries, and configuration) into an **image**. It shares the host operating-system kernel, so it does not include a complete guest OS and behavior can still depend on CPU architecture, kernel features, configuration, and external services.

Containers offer a range of control between Lambda and virtual machines. ECS/EKS tasks can run longer than a standard Lambda invocation and can be scheduled as services or jobs; the compute layer determines how much infrastructure you manage.

But now a new problem: real applications run *hundreds* of containers. Who restarts one when it crashes? Who spreads them across machines? Who wires them to the load balancer? Doing this by hand is like being a harbor master directing every crane manually. You need an **orchestrator** — a robotic harbor master. AWS provides **ECS** (Elastic Container Service, AWS-native orchestration) and **EKS** (Elastic Kubernetes Service, managed Kubernetes). Choose based on orchestration requirements, existing skills/tooling, portability, and integration needs.

## ECS vocabulary — learn these four words cold

| ECS term | What it is | Analogy |
|---|---|---|
| **Task Definition** | JSON blueprint: which image, CPU/RAM, ports, env vars, IAM roles | The recipe |
| **Task** | One running copy of that definition | A dish cooked from the recipe |
| **Service** | Maintains a desired number of tasks and replaces unhealthy tasks; can integrate with a load balancer when configured | The babysitter |
| **Cluster** | Logical grouping of the infrastructure the tasks run on | The kitchen |

## Launch types: EC2 vs Fargate

```
                 ECS or EKS (the orchestrator)
                        /              \
             EC2 capacity          Fargate capacity
             ----------------      ---------------------
             YOU manage the        NO instances visible.
             instances (patch,     Declare CPU + RAM per
             scale, choose type)   task. AWS runs it.
             + GPUs possible       + zero server mgmt
             + Spot instances      + Fargate Spot for
               for cost tricks       interruptible work
                                   - NO GPUs
```

- **ECS on EC2 capacity**: you manage the EC2 instances, including instance selection, scaling, and patching. It supports **GPUs** and EC2 Spot capacity.
- **Fargate**: serverless compute for ECS or EKS. You declare supported CPU and memory per task; AWS manages the underlying servers. Linux tasks on current platform versions receive 20 GiB ephemeral storage by default, configurable up to 200 GiB; this storage is task-local and not durable shared storage. Choose Fargate when the scenario favors isolation and minimal infrastructure management and its resource limits fit.

**GPU trap:** Fargate does not support GPU task definitions. For ECS GPU workloads, use ECS on EC2 or **ECS Managed Instances**; the latter lets AWS manage instance provisioning, scaling, patching, and maintenance while providing GPU-capable EC2 instances. EKS GPU workloads also require compatible node capacity, not Fargate.

**Compute option to know:** Fargate is not an orchestrator; it is a compute option for ECS and EKS. ECS also offers **ECS Managed Instances**, where AWS manages EC2-based capacity, including specialized instance types, while ECS remains the orchestrator. For maximum host control, operate your own ECS-on-EC2 capacity.

## Choosing ECS or EKS

Choose **EKS** when Kubernetes APIs, ecosystem tools, existing Kubernetes workloads or skills, or Kubernetes portability are requirements. Choose **ECS** when you want AWS-native orchestration with simpler AWS-specific operations and do not need Kubernetes compatibility. Use the full constraints; a single keyword such as "cloud migration" is not decisive.

## ECR — the image warehouse

**ECR (Elastic Container Registry)** stores container images (private repositories integrate with IAM). ECR offers **basic scanning** for OS package CVEs and **enhanced scanning** through Amazon Inspector for OS and programming-language package vulnerabilities, including continuous scanning. Match the required scan scope and frequency to the question.

## The two common ECS task roles

An ECS task definition can specify an execution role for the ECS/Fargate agent and a task role for application code. The execution role is needed for agent actions such as pulling private images or writing logs; it is not always required if no such actions need permissions.

| Role | Used by | For | Symptom when wrong |
|---|---|---|---|
| **Task Execution Role** | ECS/Fargate agent | Agent actions such as pulling private images, writing logs, or retrieving referenced secrets | "Task fails to start / **can't pull image**" |
| **Task Role** | Your app code inside | What the **app does once running**: S3, DynamoDB, SQS calls | "**App gets AccessDenied** calling DynamoDB" |

Hook: **Execution = getting the container up. Task Role = what the app does once it's up.**

## Networking and scaling facts

- **`awsvpc` network mode**: each task gets its own ENI and task-level security groups. Containers in the same task share that task network; tasks do not. Fargate requires `awsvpc`.
- **ALB dynamic host-port mapping**: with ECS on EC2 using `bridge` network mode, an Application Load Balancer can route to multiple tasks of the same service on one instance, each registered on a dynamically assigned host port. With `awsvpc`, tasks have their own ENIs and typically register task IPs directly.
- **Service Auto Scaling**: scale task count on suitable CloudWatch metrics such as CPU or memory. For queue workers, scale on backlog per task (queue depth divided by running task count) or another metric tied to acceptable processing delay; raw queue depth alone may not be proportional to the required capacity.
- **Fargate Spot**: discounted Fargate capacity for **interruption-tolerant** workloads; handle interruption notices and graceful shutdowns.

## The compute ladder (which service for which job)

| Signal in question | Answer |
|---|---|
| Event-driven, runs **< 15 min** | Lambda |
| Containers, **no infrastructure management** | Fargate |
| Containers needing **GPU / host control / EC2 Spot** | ECS on EC2 (or ECS Managed Instances when AWS should manage EC2 capacity) |
| **Kubernetes APIs, ecosystem, existing workloads, or portability** | EKS |
| Classic web app, "just deploy my code" | Elastic Beanstalk |
| Full OS control, custom everything | EC2 |

## Question patterns

> *"Run containers without managing any servers or clusters of instances"* → **Fargate** (the phrase "no server management" is the trigger)
> *"Company runs Kubernetes on-premises and wants to migrate to AWS with minimal changes"* → **EKS** (existing Kubernetes workloads are a strong EKS signal)
> *"ECS task fails to start; error pulling image from ECR"* → **Task Execution Role** (launch plumbing = execution role)
> *"Application inside the container gets AccessDenied calling DynamoDB"* → **Task Role** (app-level permissions once running)
> *"Containerized GPU-based ML inference, minimize infrastructure management"* → **ECS Managed Instances** (GPU-capable EC2 capacity managed by AWS); choose ECS on EC2 when host-level control is needed
> *"Automatically scan container images for vulnerabilities"* → **ECR image scanning** (built into the registry)
> *"Assign a dedicated security group to each task"* → **awsvpc network mode** (task-level ENI/SG; containers in one task share it)
> *"Avoid vendor lock-in / portable across clouds"* → **EKS** (Kubernetes is the portability play)
> *"Cost-optimize fault-tolerant containerized batch jobs on Fargate"* → **Fargate Spot** (interruptible = Spot)
> *"Scale queue-worker tasks to keep message wait time within a target"* → **ECS Service Auto Scaling** using backlog per task (or an appropriate metric)

## Pocket card

| Keyword | Answer |
|---|---|
| "No server management" + containers | Fargate |
| Kubernetes APIs / tooling / portability | EKS |
| GPUs for ECS containers | ECS Managed Instances (managed GPU capacity) or ECS on EC2; never Fargate |
| Can't pull image / can't write logs | Task Execution Role |
| App AccessDenied to AWS service | Task Role |
| Recipe / blueprint | Task Definition |
| Keeps N copies running + ALB | Service |
| Image storage + CVE scanning | ECR; basic OS scans or enhanced Inspector scans for OS and language packages |
| Per-task ENI + security group | awsvpc mode |
| Cheap interruptible Fargate | Fargate Spot; design for interruption |
| Multiple ECS-on-EC2 tasks, one instance | ALB dynamic host-port mapping with `bridge` mode |
| Fargate task scratch space | Ephemeral storage: 20 GiB default on current platforms, up to 200 GiB; not durable |

For failed ECS deployments, the deployment circuit breaker can detect failure and roll back to the last completed deployment when configured. It applies to rolling deployments. For traffic validation and controlled traffic shifting, consider a supported ECS blue/green strategy.

## Current AWS references

- [ECS launch types and capacity providers](https://docs.aws.amazon.com/AmazonECS/latest/developerguide/capacity-launch-type-comparison.html)
- [ECS Managed Instances](https://docs.aws.amazon.com/AmazonECS/latest/developerguide/ManagedInstances.html)
- [GPU workloads on ECS Managed Instances](https://docs.aws.amazon.com/AmazonECS/latest/developerguide/managed-instances-gpu.html)
- [Fargate task storage](https://docs.aws.amazon.com/AmazonECS/latest/developerguide/fargate-task-storage.html)
- [ECS task IAM role](https://docs.aws.amazon.com/AmazonECS/latest/developerguide/task-iam-roles.html)
- [ECS task execution role](https://docs.aws.amazon.com/AmazonECS/latest/developerguide/task_execution_IAM_role.html)
- [ECS deployment failure detection and rollback](https://docs.aws.amazon.com/AmazonECS/latest/developerguide/deployment-failure-detection.html)
- [ECS service scaling from SQS queues](https://docs.aws.amazon.com/AmazonECS/latest/developerguide/service-autoscaling-queue.html)

Next is Elastic Beanstalk, which abstracts more of the application environment setup.
