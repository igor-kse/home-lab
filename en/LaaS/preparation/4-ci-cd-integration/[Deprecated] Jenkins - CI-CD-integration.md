# [Deprecated] CI/CD integration: connecting projects to Jenkins, Forgejo and SonarQube

> This instruction describes the former Forgejo + Jenkins chain and is saved as reference material for the migration time. The target architecture uses GitLab CE, GitLab CI/CD and self-managed GitLab Runner.

## 1. Appointment

This instruction describes the general procedure for connecting a new project to an already deployed local infrastructure:

```text
Forgejo → Jenkins agent → build/test → SonarQube → Quality Gate → package → optional deploy
```

Repositories, branches, project keys, build images, test commands, artifacts, and runtime parameters are recorded in a separate project instruction.

Before starting, the following shall be completed:

- [Jenkins installation](../2-cicd/%5BDeprecated%5D%20Jenkins/Jenkins.md);
- [Installation and initial configuration of SonarQube](../3-sonarqube/SonarQube.md);
- Configure Forgejo according to the instructions of the infrastructure project;
- connect Jenkins agent with Docker CLI and access to Docker socket.

---

## 2. Basic model of project connection

The recommended scheme separates application repositories and pipeline configuration:

```text
Forgejo service account, read-only application access
        |
        +-- pipeline repository, branch main
        |       `-- <job-name>/Jenkinsfile
        |
        `-- application repository, target branch
                |
                v
Jenkins Pipeline script from SCM
        |
        +-- automatic checkout pipeline repository
        `-- explicit checkout application repository
                |
                v
docker-agent → isolated build containers
                |
                +-- compile
                +-- test and coverage
                +-- SonarQube analysis
                +-- Quality Gate
                `-- package / optional deploy
```

This option allows:

- Do not add Jenkinsfile to the application repository;
- Change the local pipeline regardless of the original corporate CI;
- Provide Jenkins with only minimal read access to application repositories;
- Store deploy scripts and infrastructure Dockerfiles separately from the application;
- Clearly distinguish between checkout pipeline configurations and checkout applications.

If the project command prefers to store Jenkinsfile next to the code, one application repository can be used. This should be a conscious design decision, not a hidden difference from the overall process.

---

## 3. Check the readiness of the infrastructure

Before connecting each project, check:

```text
Jenkins controller available
docker-agent online
built-in node possessed 0 executors
Forgejo available
SonarQube status UP
Docker daemon available agent
```

On Fedora:

```bash
sudo docker exec jenkins-agent docker version
```

```bash
sudo docker exec jenkins-agent getent hosts forgejo
```

```bash
sudo docker exec jenkins-agent curl -fsS http://forgejo:3000/api/healthz
```

```bash
sudo docker run --rm --network sonarqube curlimages/curl:8.16.0 \
  -fsS http://sonarqube:9000/api/system/status
```

Check for Docker networks that use the pipeline:

```bash
sudo docker network inspect infrastructure >/dev/null
```

```bash
sudo docker network inspect sonarqube >/dev/null
```

Normal compile/test containers use a default network; scanner connects to a network where SonarQube is available; runtime deploys uses a separate project network.

---

## 4. Check out Jenkins plugins

Open:

```text
Manage Jenkins → Plugins → Installed plugins
```

The basic scheme requires:

```text
Pipeline
Git
Credentials Binding
JUnit
SonarQube Scanner
Pipeline: Stage View
```

Plugin ID visual representation of stages:

```text
pipeline-stage-view
```

`Docker Pipeline` (`docker-workflow`) optional if Jenkinsfile launches containers with normal commands `docker run` and `docker build` via Docker CLI agent.

After installing or updating plugins, perform secure restart Jenkins only after completion of active jobs, then make sure the agent is back again `online`.

---

## 5. Give Jenkins access to Forgejo

### 5.1. Select an access model

If Jenkins reads multiple repositories, use a separate Forgejo service account. Repository deploy key is only suitable for a limited script of a single repository.

Recommended Account Properties:

```text
Admin:      off
Restricted: on, if available
Access:     Read only repositories into scope CI
```

Do not use a personal developer account or give the organization global write access.

In the project instructions, note:

- name of service account;
- list of available repositories;
- permission for each repository;
- Jenkins credential ID.

### 5.2. Create an SSH key

The key is created on Fedora, with a separate name for its purpose:

```bash
ssh-keygen -t ed25519 -a 100 \
  -C "jenkins-<scope>-read" \
  -f ~/.ssh/id_ed25519_jenkins_<scope>
```

If the file already exists, first check its purpose and do not confirm the overwrite automatically.Passphrase save to Jenkins Credentials along with the private key.

Public key, add to:

```text
Forgejo → User Settings → SSH / GPG Keys → Add Key
```

Verify the created key without relying on default identities `~/.ssh/config`:

```bash
ssh -i ~/.ssh/id_ed25519_jenkins_<scope> \
  -o IdentitiesOnly=yes \
  -T -p 2222 git@<forgejo-host>
```

Then check the reading of each required branch:

```bash
GIT_SSH_COMMAND='ssh -i ~/.ssh/id_ed25519_jenkins_<scope> -o IdentitiesOnly=yes' \
  git ls-remote \
  ssh://git@<forgejo-host>:2222/<owner>/<repository>.git \
  refs/heads/<branch>
```

### 5.3. Creating Jenkins Credential

Open:

```text
Manage Jenkins
→ Credentials
→ System
→ Global credentials
→ Add Credentials
```

Fill in:

```text
Kind:        SSH Username with private key
Scope:       Global
ID:          stable-minded credential ID
Username:    git
Private Key: Enter directly
Passphrase:  passphrase keypad
Description: purpose and limits of access
```

Insert all private keys, including:

```text
-----BEGIN OPENSSH PRIVATE KEY-----
...
-----END OPENSSH PRIVATE KEY-----
```

File `.pub` credential is not inserted.

### 5.4. Check out the SSH host key Forgejo

First, compare the fingerprint key from Forgejo’s trusted local storage to the published SSH port key:

```bash
sudo ssh-keygen -lf /srv/forgejo/data/ssh/ssh_host_ed25519_key.pub
```

```bash

ssh-keyscan -p 2222 -t ed25519 <forgejo-host> 2>/dev/null \
  | ssh-keygen -lf -
```

If the host file is only inside the container:

```bash
sudo docker exec forgejo \
  ssh-keygen -lf /data/ssh/ssh_host_ed25519_key.pub
```

After a perfect match `SHA256:...` Get the host key line:

```bash
ssh-keyscan -p 2222 -t ed25519 <forgejo-host> 2>/dev/null
```

At Jenkins, open:

```text
Manage Jenkins
→ Security
→ Git Host Key Verification Configuration
→ Manually provided keys
```

Insert the full line of view:

```text
[<forgejo-host>]:2222 ssh-ed25519 AAAAC3...
```

Fingerprint `SHA256:...` It doesn't fit in this field.

---

## 6. Prepare build dependencies and caches

### 6.1. Check external and internal repositories

Before the first Jenkins build, check from a separate container to access all dependency endpoints of the application:

```bash
sudo docker run --rm curlimages/curl:8.16.0 \
  --silent --show-error \
  --output /dev/null \
  --write-out '%{http_code}\n' \
  <dependency-repository-url>
```

HTTP `200`, Redirect or auth response confirms endpoint network availability. `000`, timeout and `No route to host` Require route correction/VPN prior to pipeline launch.

### 6.2. Prepare to build images

In the instructions of the project, list the exact tags of all images and get them in advance on Fedora:

```bash
sudo docker pull <build-image>
```

```bash
sudo docker pull <test-dependency-image>
```

```bash
sudo docker pull <scanner-image>
```

```bash
sudo docker pull <runtime-image>
```

Do not use floating `latest` for reproducible pipelines.

### 6.3. Create permanent caches

Caches are stored outside Jenkins workspace, for example:

```text
/srv/jenkins/cache/<project>-gradle
/srv/jenkins/cache/<project>-npm
/srv/jenkins/cache/<project>-sonar
```

Create only the catalogues required by the project:

```bash
sudo mkdir -p /srv/jenkins/cache/<cache-name>
```

```bash
sudo chown -R <agent-uid>:<agent-gid> /srv/jenkins/cache/<cache-name>
```

```bash
sudo chmod 750 /srv/jenkins/cache/<cache-name>
```

The UID/GID must be the same as `--user` build container Cache is going through `deleteDir()` It should not be inside the application checkout.

Do not start the build container from `root` with the same cache: it will create files that are not available to unprivileged subsequent builds.

---

## 7. Check out the global integration of SonarQube

Open:

```text
Manage Jenkins → System → SonarQube installations
```

One global installation is expected:

```text
Name:                        SonarQube
Server URL:                  http://sonarqube:9000
Server authentication token: sonarqube-jenkins-token
Advanced → Webhook Secret:   sonarqube-webhook-secret
```

These are two different secrets:

- `sonarqube-jenkins-token` Allows scanner to send analysis;
- `sonarqube-webhook-secret` Check the callback quality gate.

SonarQube should have webhook:

```text
Name:   Jenkins
URL:    http://jenkins:8080/sonarqube-webhook/
Secret: significance Jenkins credential sonarqube-webhook-secret
```

Closing `/` Names are required `jenkins` and `sonarqube` They are DNS container names in the general Docker network, not user aliases Fedora.

Pipeline uses the exact installation name:

```groovy
withSonarQubeEnv('SonarQube') {
    // scanner command
}
```

For scanner running inside Docker, metadata must be saved to Jenkins workspace:

```text
--volume "${APP_WORKSPACE}:/usr/src"
--workdir /usr/src
-Dsonar.scanner.metadataFilePath=/usr/src/.scannerwork/report-task.txt
```

Otherwise, the analysis will load, but `waitForQualityGate` He won't get a task ID.

---

## 8. Design a pipeline repository

In a separate private Forgejo repository, the following structure is recommended:

```text
<pipeline-repository>/
├── <project>-<branch>/
│   ├── Jenkinsfile
│   ├── Dockerfile.runtime       # if necessary
│   └── deploy-<environment>.sh  # After designing, deploy
└── ...
```

Application repository checkout is performed explicitly in `application/`. Default Declarative Checkout Gets Pipeline Repository and Creates a Column `Declarative: Checkout SCM`.

Minimum sequence of steps:

```text
Declarative: Checkout SCM
→ Checkout application
→ Check branch
→ Configure environment
→ Prepare build image
→ Compile
→ Test
→ SonarQube analysis
→ Quality Gate
→ Build/package
→ Deploy (conditional)
→ Declarative: Post Actions
```

Pipeline rules:

- use `disableConcurrentBuilds()`;
- limit the history `buildDiscarder`;
- set a general timeout;
- Launch containers from unprivileged UID/GID;
- mount only the necessary paths and Docker socket;
- Publish test reports and artifacts;
- remove temporary containers in `post { always { ... } }`;
- carry out `deleteDir()` after publication of the results;
- Do not repeat the compile inside the runtime Docker build;
- Do not enable deploy by default until healthcheck and rollback are ready.

---

## 9. Create a Jenkins job from SCM

Open:

```text
Jenkins → New Item
```

Create an item of type `Pipeline`. Recommended general settings:

```text
Discard old builds:              on
Days to keep builds:             14
Max # of builds to keep:         10
Do not allow concurrent builds:  on
```

In the section **Pipeline**:

```text
Definition:          Pipeline script from SCM
SCM:                 Git
Repository URL:      SSH URL pipeline repository
Credentials:         credential project-instruction
Branch:              */main
Script Path:         <project>-<branch>/Jenkinsfile
Lightweight checkout: off for the first diagnostic run
```

After the first stable build, lightweight checkout can be checked separately. If the repository access error is wrong, first fix credential and host-key verification, do not change Jenkinsfile.

---

## 10. SonarQube projects and branch strategy

SonarQube Community Build is not used as a full-fledged branch-analysis mechanism for commercial editions. For independent assemblies of important long-lived branches, assign separate project keys and jobs:

```text
<application>-dev
<application>-main
```

Don’t switch one project key between `dev` and `main`: The history of metrics and quality gate is mixed.

The first analysis can create a project automatically, if the technical token has `Create Projects` and `Execute Analysis`. Otherwise, the project is created in advance, and the user is given the analysis `Execute Analysis`.

---

## 11. First test launch

First run manually with deploy turned off. Stage View must have all stages green until deploy; conditional deploy remains gray.

Check:

- checkout pipeline repository;
- checkout the exact application commit;
- build runtime version;
- test results;
- coverage report;
- Sonar analysis dashboard;
- webhook delivery HTTP `200`;
- The final Quality Gate;
- packaged artifact/runtime image;
- There are no build/test containers.

Quality Gate `OK` If there are no tests, the pipeline should explicitly report it, and the design manual should record the lack of coverage.

---

## 12. Automatic trigger

Job `Pipeline script from SCM` By default, it tracks pipeline repository, not application repository, which is cloned in-stage `pollSCM` Pipeline repository is not a trigger for application changes.

After several successful manual builds, choose one method:

- Forgejo webhook application repository via Jenkins trigger plugin installed;
- a separate service trigger job;
- Manual launch for rarely changing repositories.

In the project instructions, record repository, events, branch filter and Jenkins endpoint. Do not include webhook without branch filter if one job is intended for only one branch.

---

## 13. Deploy contract

Deploy only turns on after a separate runtime design `DEPLOY_DEV` default `false`.

Prior to activation, determine:

- target host or cluster;
- runtime Dockerfiles without reassembling the source;
- Compose/Kubernetes project name;
- Networks, ports and DNS names;
- database and migration policy;
- persistent volumes;
- runtime credentials;
- healthcheck and startup timeout;
- rollback to the previous immutable image tag;
- retention images;
- Cleaning only the resources of the current project.

Access to Host Docker Socket means that `docker run`/`docker compose` From Jenkins, the agent modifies the Docker daemon Fedora host. This is a local deploy to the server unless the deploy script explicitly sends the image to the registry or to the remote system.

Deploy script should receive an immutable image tag, end with non-zero code when healthcheck fails, and not output secrets.

---

## 14. General diagnosis

### 14.1. Stage View didn't show up

Check the plugin `Pipeline: Stage View`, The presence of completed build and explicit `stage(...)` Declarative Jenkinsfile.

### 14.2. No `Declarative: Checkout SCM`

Check:

- job `Pipeline script from SCM`;
- Jenkinsfile contains `pipeline { ... }`;
- Default checkout not deactivated `skipDefaultCheckout(true)`.

### 14.3. Forgejo checkout doesn't work

Check network health, exact Clone URL, credential ID, repository permission and host key.

Primary `Load key ... error in libcrypto` Check the private key without displaying the content:

```bash
ssh-keygen -y -f ~/.ssh/id_ed25519_jenkins_<scope> >/dev/null
```

```bash
head -n 1 ~/.ssh/id_ed25519_jenkins_<scope>
```

```bash
tail -n 1 ~/.ssh/id_ed25519_jenkins_<scope>
```

### 14.4. Docker socket unavailable

```bash
sudo docker exec jenkins-agent id
```

```bash
sudo docker exec jenkins-agent stat -c '%u:%g %a' /var/run/docker.sock
```

```bash
sudo docker exec jenkins-agent docker version
```

Correct the main agent groups. Do not add `--privileged` as a roundabout.

### 14.5. Cache brings back `EACCES`

Check the owner of the host cache and UID/GID container:

```bash
sudo chown -R <agent-uid>:<agent-gid> /srv/jenkins/cache/<cache-name>
```

### 14.6. Scanner is over, but Jenkins doesn't know the task ID

Primary `Unable to locate 'report-task.txt'` Check volume, workdir, and `sonar.scanner.metadataFilePath` Section 7.

### 14.7. Quality Gate awaits callback

Check the webhook URL that ends `/`, The latest delivery and HTTP `200`.

Primary `The incoming webhook didn't match the configured webhook secret` Replace secret with one new value immediately in Jenkins credential and SonarQube webhook. Check for duplicate global/project webhooks on the same endpoint.

Do not use analysis token as a webhook secret.

---

## 15. Project Connection Checkpoint

A project is considered to be connected to a common CI when:

- The service account has minimal repository permissions;
- SSH credential and host key checked;
- Job reads Jenkinsfile from SCM;
- application checkout receives the expected branch and commit;
- build is carried out on a dedicated agent;
- Test results and coverage are published or their absence is clearly recorded;
- SonarQube uses a separate project key;
- Quality Gate is returned via verified webhook;
- Bad Quality Gate stops package/deploy;
- artifact or runtime image is created without recompilation;
- deploy is turned off by default until runtime contract is ready;
- There are no temporary containers left after the job;
- The design instruction contains only the values and features of this application.

---

## 16. References

- [Jenkins: basic instructions](../2-cicd/%5BDeprecated%5D%20Jenkins/Jenkins.md)
- [SonarQube: Installation and Connection](../3-sonarqube/SonarQube.md)
- [Jenkins Pipeline: Stage View](https://plugins.jenkins.io/pipeline-stage-view/)
- [Jenkins Declarative Pipeline syntax](https://www.jenkins.io/doc/book/pipeline/syntax/)
- [SonarQube: Jenkins Quality Gate](https://docs.sonarsource.com/sonarqube-community-build/analyzing-source-code/ci-integration/jenkins-integration/pipeline-pause)
- [SonarScanner CLI Docker image](https://hub.docker.com/r/sonarsource/sonar-scanner-cli)
- [Forgejo repository permissions](https://forgejo.org/docs/latest/user/repo-permissions/)
