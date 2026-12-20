# LibraryApp DevOps Lab – Step-by-Step Guide

Do the steps **in order**. **Part A** happens on your laptop and needs no AWS.
**Part B** is AWS, at the end: do it in 1–2 sittings so the EC2 instance doesn't run for days.

Symbols used:
- 💻 = type this command
- ✅ = what you should see if it worked
- 📸 = take a screenshot for the report (save it as `figXX-name.png` in a `screenshots` folder)

> **Windows note:** use **PowerShell** for `python`, `pip` and `docker` commands, and **Git Bash**
> for `git` and anything ending in `.sh`.

---

# PART A — ON YOUR LAPTOP (no AWS)

## A1. Install the software (≈ 45 min)

1. **Git**: download from https://git-scm.com/download/win → Next, Next, Finish (keep defaults).
2. **VS Code**: https://code.visualstudio.com → install.
3. **Python 3.12**: https://www.python.org/downloads/ → on the first screen **tick "Add python.exe to PATH"** → Install.
4. **Docker Desktop**: https://www.docker.com/products/docker-desktop/ → install → restart the laptop when asked →
   open Docker Desktop and wait until the bottom-left shows **"Engine running"** (green).
   - If it asks to install/update **WSL**, accept. It needs this.
5. Open **PowerShell** and check each one:

   💻
   ```powershell
   git --version
   python --version
   docker --version
   docker compose version
   ```
   ✅ Each prints a version number (Python should be 3.12.x).

## A2. Create accounts (≈ 20 min)

1. **GitHub**: sign up at https://github.com if you don't have an account.
2. **DockerHub**: sign up at https://hub.docker.com. Remember your **username** (lowercase).
3. Create a **DockerHub access token**:
   1. hub.docker.com → click your avatar (top right) → **Account settings**
   2. **Personal access tokens** → **Generate new token**
   3. Description: `jenkins-libraryapp`, Expiration: 30 days, Access permissions: **Read & Write**
   4. **Generate** → **copy the token** and save it in a private Notepad file. It is shown only once.
   - 📸 the token creation page (**hide or blur the token itself** before putting it in the report)
   - ⚠️ Never put this token in any file you commit to GitHub.
4. **AWS** account: sign up at https://aws.amazon.com now (it needs a card and phone verification, which
   can take a day), but **don't launch anything yet**.

## A3. Open the project and make it yours (≈ 15 min)

1. Unzip `libraryapp.zip` to e.g. `C:\Users\<you>\Projects\libraryapp`.
2. Open VS Code → **File → Open Folder** → choose the `libraryapp` folder.
3. Open `Jenkinsfile`. Find this line and put your DockerHub username:
   ```groovy
   DOCKERHUB_USER       = 'CHANGE_ME'          // <-- your DockerHub username
   ```
4. Open `monitoring/values.yaml` and change `adminPassword` to your own Grafana password.
5. (Recommended) Read the three `app.py` files once so you can explain them in the viva.
   They are short and commented.

## A4. Run the unit tests on your laptop (≈ 15 min)

In VS Code open a terminal (**Terminal → New Terminal**, PowerShell).

💻 Repeat for each service (`catalog-service`, `borrow-service`, `frontend`):
```powershell
cd catalog-service
python -m venv .venv
.\.venv\Scripts\Activate.ps1
pip install -r requirements.txt -r requirements-dev.txt
python -m pytest tests -v
deactivate
cd ..
```
- If PowerShell says *"running scripts is disabled"*, run this once and try again:
  `Set-ExecutionPolicy -Scope CurrentUser RemoteSigned`

✅ `11 passed` (catalog), `7 passed` (borrow), `7 passed` (frontend), **25 unit tests in total**.
📸 one terminal showing the passing tests.

## A5. Run the whole app with Docker (≈ 15 min)

1. Make sure Docker Desktop is running.
2. 💻 In the project folder:
   ```powershell
   docker compose up --build
   ```
   The first time takes a few minutes (it downloads Python and PostgreSQL images).
3. ✅ Logs stop scrolling and you see lines like `Listening at: http://0.0.0.0:5000`.
4. Open **http://localhost:5000** in your browser.
   - ✅ You see 5 books.
   - Borrow a book: choose a book, type your name, copies = 1, click **Borrow** → ✅ the Borrows page shows it.
   - Go back to Books → ✅ that book's copies went down by 1.
   - Try borrowing 3 copies of *"The Art of Computer Security"* (it only has 2) → ✅ red error message.
   - Open http://localhost:5000/metrics → ✅ lots of `flask_http_request_...` lines.
   - 📸 books page, borrows page, error message
5. Stop it: press **Ctrl + C**, then 💻
   ```powershell
   docker compose down -v
   ```

## A6. Run the Selenium functional tests with Docker (≈ 15 min)

💻
```powershell
docker compose -f docker-compose.yml -f docker-compose.test.yml up --build --abort-on-container-exit --exit-code-from tests
```
✅ At the end: `6 passed`, then the containers stop.

- Open `functional-tests\reports\selenium-report.html` in your browser → ✅ 6 green tests. 📸
- Clean up: 💻 `docker compose -f docker-compose.yml -f docker-compose.test.yml down -v`

**Practice the failure demo (optional):** in `functional-tests/test_ui.py`, change
`assert "LibraryApp v" in ...` to `assert "LibraryApp v99" in ...`, run the command again →
✅ 1 failed, and `functional-tests\screenshots\test_version_shown_in_footer.png` is created.
**Change it back afterwards.**

> If your laptop has an **Apple M1/M2/M3** chip, change `selenium/standalone-chrome` to
> `selenium/standalone-chromium` in `docker-compose.test.yml` for local runs only (EC2 is fine with chrome).

## A7. Push images to DockerHub by hand (≈ 15 min)

This checks that your token works before Jenkins needs it.

💻 (replace `yourname` with your DockerHub username)
```powershell
docker login -u yourname
# Password: paste the ACCESS TOKEN (not your account password)

$env:DOCKERHUB_USER="yourname"; $env:IMAGE_TAG="dev"
docker compose build
docker compose push catalog-service borrow-service frontend
```
✅ `Login Succeeded`, then 3 pushes. On hub.docker.com → **Repositories** you see
`libraryapp-catalog-service`, `libraryapp-borrow-service`, `libraryapp-frontend`.
- If they are private, open each one → Settings → make it **Public**.
- 📸 your DockerHub repositories page

## A8. Try the load test locally (optional practice, ≈ 10 min)

💻
```powershell
docker compose up -d --build
python -m venv .venv-locust; .\.venv-locust\Scripts\Activate.ps1
pip install locust
locust -f load/locustfile.py --host http://localhost:5000
```
Open http://localhost:8089 → Users: 20, Ramp up: 5 → **Start**. Watch for a minute, then **Stop**.
Close with Ctrl + C, then `deactivate` and `docker compose down -v`.
(This is only practice; the real measurements are done on EC2 in step B14.)

## A9. Put the code on GitHub (≈ 15 min)

1. github.com → **+** (top right) → **New repository** → Name: `libraryapp` → **Public** →
   **don't** tick README → **Create repository**.
2. 💻 In **Git Bash**, inside the project folder (use your own name and email):
   ```bash
   git config --global user.name "Amtul Momin"
   git config --global user.email "you@example.com"
   git init
   git add .
   git commit -m "LibraryApp: microservices, tests, Docker, Kubernetes, monitoring, Jenkinsfile"
   git branch -M main
   git remote add origin https://github.com/<your-github-username>/libraryapp.git
   git push -u origin main
   ```
   - When it asks you to log in, a browser window opens. Sign in to GitHub there.
3. ✅ Refresh the GitHub page: all folders are there. 📸
4. Check that **no `.venv` folders and no token** were uploaded.

## A10. Rehearse Kubernetes on your laptop (OPTIONAL, only if you have 16 GB RAM)

Skip this if your laptop has 8 GB RAM. You'll do it on EC2 anyway.
Practising here means fewer surprises on AWS.

1. Install **kubectl**, **minikube** and **helm** (PowerShell as Administrator):
   ```powershell
   winget install Kubernetes.kubectl Kubernetes.minikube Helm.Helm
   ```
   Close and reopen the terminal.
2. 💻
   ```powershell
   minikube start --driver=docker --cpus=2 --memory=6g
   minikube addons enable metrics-server
   kubectl get nodes
   ```
   ✅ `minikube   Ready`
3. Deploy the images you pushed in A7. 💻 In **Git Bash**:
   ```bash
   DOCKERHUB_USER=yourname IMAGE_TAG=dev bash scripts/deploy.sh
   kubectl port-forward svc/frontend 5000:5000 -n library
   ```
   Open http://localhost:5000 → ✅ the app works on Kubernetes. Ctrl + C to stop.
4. Monitoring rehearsal (needs ~2 GB more memory):
   ```bash
   helm repo add prometheus-community https://prometheus-community.github.io/helm-charts
   helm upgrade --install monitoring prometheus-community/kube-prometheus-stack -n monitoring --create-namespace -f monitoring/values.yaml --wait --timeout 10m
   kubectl apply -f monitoring/servicemonitor.yaml -f monitoring/dashboard-configmap.yaml
   kubectl port-forward svc/monitoring-grafana 3000:80 -n monitoring
   ```
   Open http://localhost:3000 → login `admin` / your password → Dashboards → **LibraryApp Monitoring**.
5. When done: 💻 `minikube delete`

## A11. Start the report now (≈ 2–3 h)

You can write about half the report before touching AWS. Use the same section structure as the
example report:

1. **Introduction**: the problem (an organization needs a scalable, monitored microservices app)
   and your solution in one paragraph. Add a links table (GitHub, DockerHub; the EC2 IP is filled in later).
2. **Application description and architecture**:
   - Table of the 4 components (copy the table from README.md and add the endpoints from the top of each `app.py`).
   - "How the services interact": the borrow flow is *browser → frontend POST /borrow →
     borrow-service POST /api/borrows → catalog-service GET /api/books/<id> + POST /reserve → PostgreSQL*.
   - **Draw your own architecture diagram** (draw.io / diagrams.net): EC2 box containing Jenkins,
     Docker, and a Minikube box with two namespaces (`library`: 4 deployments + PV; `monitoring`:
     Prometheus, Grafana). Outside: GitHub (webhook → Jenkins), DockerHub (Jenkins pushes,
     Kubernetes pulls), the user's browser.
   - Repository structure (the tree from README.md).
3. **Tools and versions** table (fill in the exact versions later from EC2).
4. **Pipeline design**: one paragraph per stage (read the comments in the `Jenkinsfile`).
5. **Appendices**: paste the Jenkinsfile, Dockerfiles, compose files, k8s files, monitoring files and scripts.

✅ **End of Part A.** You now have working code on GitHub, images on DockerHub, and half a report.

---

# PART B — AWS (do it in 1–2 sittings)

> 💰 **Cost:** m7i-flex.large is Free Tier eligible on new accounts, but **stop the instance every time
> you finish working** (EC2 → select instance → Instance state → **Stop**). After you stop and start it,
> the public IP changes (see B16).

## B1. Launch the EC2 instance (≈ 10 min)

1. Log in to https://console.aws.amazon.com → pick a region at the top right (e.g. **Europe (Stockholm) eu-north-1**
   or **Asia Pacific (Mumbai) ap-south-1**). Use the same region every time.
2. Search **EC2** → **Instances** → **Launch instances**.
3. Fill in:
   - **Name:** `devops-lab-final`
   - **AMI:** Ubuntu → **Ubuntu Server LTS** (64-bit x86)
   - **Instance type:** **m7i-flex.large** (2 vCPU, 8 GiB). **Not** c7i-flex.large (too little memory).
     If m7i-flex.large isn't offered, use **t3.large** (not free, small hourly cost).
   - **Key pair:** *Proceed without a key pair* is fine (we use EC2 Instance Connect), or create one.
   - **Network settings → Edit** → *Create security group*, name `devops-lab-sg`. Keep the SSH rule but set
     *Source type* = **Anywhere**. Then **Add security group rule** for each of these (Type: Custom TCP, Source: Anywhere):

     | Port | Purpose |
     |---|---|
     | 8080 | Jenkins + GitHub webhook |
     | 5000 | LibraryApp |
     | 3000 | Grafana |
     | 9090 | Prometheus |
     | 8089 | Locust (optional) |
   - **Storage:** change 8 → **30** GiB (gp3).
4. **Launch instance** → **View all instances** → wait until *Instance state* = **Running** and *Status check* = **2/2 passed**.
5. 📸 the running instance (with the instance type visible) and the security group's **Inbound rules** tab.

> The rules must be **Inbound** rules. Adding them as outbound rules is a common mistake, and Jenkins won't load.

## B2. Connect to the instance (≈ 2 min)

Select the instance → **Connect** → tab **EC2 Instance Connect** → user `ubuntu` → **Connect**.
✅ A black terminal opens in the browser, with a prompt like `ubuntu@ip-172-31-...:~$`.

Note your **Public IPv4 address** from the instance details. It's written as `<EC2-IP>` below.

## B3. Install Java, Jenkins, Docker, kubectl, Minikube, Helm (≈ 10 min)

💻 Paste this whole block into the EC2 terminal:
```bash
sudo apt update && sudo apt install -y fontconfig openjdk-21-jre curl git python3-venv

# Jenkins (official repository)
sudo mkdir -p /etc/apt/keyrings
sudo wget -O /etc/apt/keyrings/jenkins-keyring.asc https://pkg.jenkins.io/debian-stable/jenkins.io-2026.key
echo "deb [signed-by=/etc/apt/keyrings/jenkins-keyring.asc] https://pkg.jenkins.io/debian-stable binary/" | sudo tee /etc/apt/sources.list.d/jenkins.list > /dev/null
sudo apt update && sudo apt install -y jenkins

# Docker
sudo apt install -y docker.io docker-compose-v2
sudo usermod -aG docker jenkins
sudo usermod -aG docker ubuntu
sudo systemctl restart jenkins

# kubectl
curl -LO "https://dl.k8s.io/release/$(curl -Ls https://dl.k8s.io/release/stable.txt)/bin/linux/amd64/kubectl"
sudo install -m 0755 kubectl /usr/local/bin/kubectl && rm kubectl

# Minikube
curl -LO https://storage.googleapis.com/minikube/releases/latest/minikube-linux-amd64
sudo install minikube-linux-amd64 /usr/local/bin/minikube && rm minikube-linux-amd64

# Helm
curl -fsSL https://raw.githubusercontent.com/helm/helm/main/scripts/get-helm-3 | bash
```
- If the Jenkins step fails with a **key / NO_PUBKEY / 404** error, the signing key has changed. Open
  https://www.jenkins.io/doc/book/installing/linux/ (Debian/Ubuntu, *LTS*) and use the key URL shown there.

💻 Check everything:
```bash
java -version; docker --version; docker compose version
kubectl version --client; minikube version; helm version
sudo systemctl status jenkins --no-pager | head -5
```
✅ All print versions; Jenkins shows **active (running)**. 📸 (Write these versions into your tools table.)

## B4. Start Minikube as the jenkins user (≈ 5 min)

The pipeline runs as the user `jenkins`, so the cluster must belong to that user.

💻
```bash
sudo su - jenkins -s /bin/bash
minikube start --driver=docker --cpus=2 --memory=6g
minikube addons enable metrics-server
kubectl get nodes
kubectl get pods -A
exit
```
✅ `minikube   Ready`, and the `kube-system` pods are Running. 📸
(The final `exit` takes you back to the `ubuntu` user.)

## B5. Jenkins first-time setup (≈ 10 min)

1. 💻 Get the unlock password:
   ```bash
   sudo cat /var/lib/jenkins/secrets/initialAdminPassword
   ```
2. In your browser open **http://<EC2-IP>:8080** → paste the password → **Continue**. 📸
3. **Install suggested plugins** → wait.
4. Create the admin user (your own username/password, your name, email) → **Save and Continue**. 📸
5. Jenkins URL: `http://<EC2-IP>:8080/` → **Save and Finish** → **Start using Jenkins**. 📸 URL page + dashboard.

## B6. Install the extra plugins (≈ 5 min)

**Manage Jenkins → Plugins → Available plugins**. Search, tick each one, then click **Install**:
- **GitHub** (GitHub plugin)
- **Docker Pipeline**
- **HTML Publisher**
- **Pipeline: Stage View**
- **Timestamper**
- (JUnit and Git are already installed with the suggested plugins)

Tick **"Restart Jenkins when installation is complete"**, then log in again.
📸 Manage Jenkins → Plugins → **Installed plugins**, searching for each one.

## B7. Add the DockerHub credential (≈ 2 min)

**Manage Jenkins → Credentials → System → Global credentials (unrestricted) → Add Credentials**:
- Kind: **Username with password**
- Username: your DockerHub username
- Password: **your DockerHub access token**
- ID: **`dockerhub`** (exactly this, because the Jenkinsfile uses it)
- Description: DockerHub token
→ **Create**. 📸 (the list, not the secret)

## B8. Allow the Selenium HTML report to display (≈ 1 min)

Jenkins blocks the report's styling by default, so it shows up blank.
**Manage Jenkins → Script Console** → paste → **Run**:
```groovy
System.setProperty("hudson.model.DirectoryBrowserSupport.CSP", "")
```
(This resets when Jenkins restarts; run it again if the report looks blank later.)

## B9. Create the pipeline job (≈ 3 min)

1. Dashboard → **New Item** → name `libraryapp-pipeline` → **Pipeline** → OK.
2. **Triggers:** tick **GitHub hook trigger for GITScm polling**.
3. **Pipeline:**
   - Definition: **Pipeline script from SCM**
   - SCM: **Git**
   - Repository URL: `https://github.com/<your-github-username>/libraryapp.git`
   - Branch Specifier: `*/main`
   - Script Path: `Jenkinsfile`
4. **Save**. 📸 the configuration.

## B10. First build (manual) (≈ 15–20 min)

1. Click **Build Now**. The first build is manual so Jenkins learns the parameters and the webhook trigger.
2. Click the build number → **Console Output** to watch it.
3. ✅ All 8 stages turn green. The **Cleanup** stage waits 15 minutes and then deletes everything.
   During those 15 minutes, open:
   - **http://<EC2-IP>:5000**: LibraryApp → borrow a book 📸
   - **http://<EC2-IP>:3000**: Grafana (admin / your password) → **Dashboards → LibraryApp Monitoring** 📸
   - **http://<EC2-IP>:9090** → **Status → Targets**: `serviceMonitor/monitoring/libraryapp` with all targets **UP** 📸
   - Grafana → **Connections → Data sources**: Prometheus (default) 📸
4. Screenshots to take from this build:
   - Console: Code Fetch (repo URL, branch, commit, git status) 📸
   - Console: Code Build in the `python:3.12-slim` agent 📸
   - **Test Result** page (25 unit + 6 Selenium = 31 tests) 📸
   - Console: docker images built and pushed 📸 + DockerHub showing tags `1` and `latest` 📸
   - **Selenium Functional Report** link on the build page 📸
   - Console: Deploy (pods, services, HPA, PV/PVC Bound, "Smoke test passed") 📸
   - Console: Helm install of kube-prometheus-stack 📸
   - Console: Cleanup → "Remaining LibraryApp images: none" 📸
   - Job page → **Stage View** 📸

If a stage fails, read the red stage's log, fix the problem, push the fix, and **write it down for the
Problems section** (what went wrong → cause → what you did → result).

## B11. GitHub webhook (≈ 5 min)

1. GitHub → your repo → **Settings → Webhooks → Add webhook**:
   - Payload URL: `http://<EC2-IP>:8080/github-webhook/` (**keep the trailing `/`**)
   - Content type: **application/json**
   - Which events: **Just the push event**
   - **Add webhook**
2. ✅ Refresh after a few seconds: a green ✔ next to the webhook (Recent Deliveries → response **200**). 📸 both.
3. Test it: in Git Bash on your laptop make a small change (e.g. add a line to README.md), then
   ```bash
   git commit -am "Test webhook" && git push
   ```
   ✅ Jenkins starts a build by itself; the build page says **"Started by GitHub push by <you>"**. 📸

## B12. Failure demo (≈ 15 min)

1. In `functional-tests/test_ui.py`, last test, change `"LibraryApp v"` to `"LibraryApp v99"`.
2. `git commit -am "Demo: break a Selenium test on purpose" && git push`
3. ✅ The build fails at **Functional Tests**; Deploy, Monitoring and Cleanup are **skipped** (grey in Stage View). 📸
4. On the build page: **Test Result** shows 1 failure 📸; **Build Artifacts** contains
   `test_version_shown_in_footer.png` → open it 📸.
5. Revert it: change `v99` back to `v`, commit, push → ✅ green build again.

## B13. Keep-running build for the experiments

**Build with Parameters** → **untick RUN_CLEANUP** → Build. 📸 the parameters page.
When the Monitoring stage is green, the app stays up.

For all experiments, open **two or three** EC2 Instance Connect tabs and in each one run:
```bash
sudo su - jenkins -s /bin/bash
cd ~/workspace/libraryapp-pipeline
```
Keep Grafana open in your browser with the time range set to **Last 15 minutes**.

> If the app or Grafana stop loading in the browser, restart the tunnels: `bash scripts/port-forward.sh`

### E1. Distributed deployment and persistent storage (≈ 10 min)
```bash
kubectl get pods -n library -o wide                  # 📸 all pods Running
kubectl get deploy,svc,hpa,pvc -n library; kubectl get pv   # 📸 PVC "Bound"
```
1. In the browser, borrow a book (name it e.g. `Before DB restart`). 📸
2. Delete the database pod:
   ```bash
   kubectl delete pod -l app=postgres -n library
   kubectl get pods -n library -w        # new postgres pod Running → Ctrl+C   📸
   ```
3. Refresh the **Borrows** page → ✅ the borrow is still there. 📸 *(the data lives on the PersistentVolume, not inside the pod)*

### E2. Horizontal Pod Autoscaling (≈ 10 min)
- Tab 1: 💻 `kubectl get hpa -n library -w`
- Tab 2: 💻 `bash scripts/load-hpa.sh 4` (adds one load pod per minute)
- ✅ catalog-service CPU climbs far above 50% and REPLICAS goes 1 → up to 5. 📸 both tabs,
  `kubectl get pods -n library` 📸, Grafana CPU + HPA panels 📸
- Note the time, CPU% and replicas each minute in a table, like the example report.
- Stop: 💻 `bash scripts/stop-load.sh` → ✅ CPU drops; about 1–2 minutes later replicas go back down to 1. 📸 the HPA + Grafana

### E3. Fault tolerance (≈ 5 min)
- Tab 1: 💻 `bash scripts/check-availability.sh "" 90`
- Tab 2 (a few seconds later): 💻 `bash scripts/kill-pod.sh frontend` → watch the replacement become Ready → Ctrl + C
- ✅ Tab 1 keeps printing `HTTP 200` and ends with e.g. `Summary: 180 successful, 0 failed`. 📸 both + Grafana *Ready pods* / *Container restarts* panels

### E4. Load test before and after autoscaling (≈ 30 min)
Install Locust once (as the jenkins user):
```bash
python3 -m venv ~/locust-venv && ~/locust-venv/bin/pip install locust
export PATH=$HOME/locust-venv/bin:$PATH
```
**Before (no HPA, 1 replica):**
```bash
kubectl delete hpa --all -n library
kubectl scale deploy frontend catalog-service --replicas=1 -n library
bash scripts/run-locust.sh before        # 10, 50, 150 users × 3 min each (≈ 11 min)
```
📸 the summary printed for each run + Grafana during the 150-user run (replicas stay at 1, CPU flat at 0.5 core).

**After (HPA on):**
```bash
kubectl apply -f k8s/07-hpa.yaml
bash scripts/run-locust.sh after
```
📸 the summaries + Grafana (replicas increase).

The script ends by printing a table of all runs (`python3 scripts/summarize-locust.py`). 📸 it.
Put the numbers in your report and compare the **150-user** row (average, p95, max, req/s).
Explain *why*: with 1 pod the CPU hits its 500m limit and gets throttled; with more pods the work is spread out.

### E5. Rolling update (≈ 10 min)
1. Tab 1: 💻 `bash scripts/check-availability.sh "" 400`
2. On your laptop, in `frontend/app.py`, change `os.getenv("APP_VERSION", "1.0")` to `"2.0"`. Push it:
   `git commit -am "Frontend version 2.0" && git push`
3. ✅ The webhook starts a new build. Because RUN_CLEANUP defaults to *true*, open the running build
   and click **Abort** only **after** the Monitoring stage finishes (or let it run the cleanup at the end).
4. In tab 1, watch the responses change from `LibraryApp v1.0` to `LibraryApp v2.0` with HTTP 200. 📸
5. 📸 the browser footer now showing v2.0; the build page saying "Started by GitHub push".

## B14. Final clean build

Run **Build Now** once more with RUN_CLEANUP ticked and let it finish completely, so you have
a fully green build showing all 8 stages including Cleanup. 📸 Stage View.

## B15. Stop the instance

EC2 → select the instance → **Instance state → Stop instance**.
Delete it (**Terminate**) only after your report is graded.

## B16. If you stop and start the instance between sessions

The public IP changes. After starting it again:
1. Note the new IP.
2. Jenkins → Manage Jenkins → System → **Jenkins URL** → update it.
3. GitHub → Settings → Webhooks → edit → update the Payload URL.
4. In EC2 Instance Connect: `sudo su - jenkins -s /bin/bash` then `minikube start` (Minikube does not start by itself).

---

# PART C — FINISH THE REPORT

Add to the sections you started in A11:
- EC2 details (instance type, region, OS, disk), security group table + screenshots
- Implementation steps B3–B11 with screenshots
- One subsection per pipeline stage, each with its screenshot
- Experiments E1–E5: what you did, the table of numbers, the screenshots, and 2–4 sentences of explanation each
- **Problems, corrective actions and impact**: a table of what actually went wrong for you
- Conclusion: what was achieved, with your main numbers (e.g. "at 150 users, autoscaling cut p95 latency from X to Y")

---

# TROUBLESHOOTING

| Problem | Fix |
|---|---|
| `http://<EC2-IP>:8080` doesn't load | Check the security group has **inbound** 8080 from 0.0.0.0/0 and is attached to the instance; `sudo systemctl status jenkins` |
| Instance Connect fails | SSH (22) inbound must allow **Anywhere** |
| `permission denied ... docker.sock` in Jenkins | `sudo usermod -aG docker jenkins && sudo systemctl restart jenkins` |
| Deploy stage: `connection refused` / `no configuration` | Minikube isn't running for the jenkins user. Run step B4 again |
| Pods stuck in `ImagePullBackOff` | `DOCKERHUB_USER` in the Jenkinsfile is wrong, or the DockerHub repos are private (make them public) |
| HPA shows `<unknown>/50%` | Wait 1–2 min; check `minikube addons enable metrics-server` was run as the jenkins user |
| Helm `--wait` times out | Not enough memory: the instance must have 8 GiB; check `kubectl get pods -n monitoring` |
| Grafana / app stop loading after the build | `bash scripts/port-forward.sh` as the jenkins user, in the job workspace |
| Selenium report page is blank | Run the Script Console command in B8 again |
| Webhook shows a red ✖ | Payload URL must end in `/github-webhook/`, and the IP must be the current one |
| `$'\r': command not found` when running a script | Windows line endings got in. The `.gitattributes` file prevents this; re-clone, or run `sed -i 's/\r$//' scripts/*.sh` |
| Disk full | `docker system prune -af` (as ubuntu, with sudo) and check the root volume is 30 GB |
