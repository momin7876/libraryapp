// LibraryApp CI/CD pipeline (8 stages)
// Started automatically by a GitHub push (webhook), or manually with "Build with Parameters".
pipeline {
    agent any

    parameters {
        booleanParam(name: 'RUN_CLEANUP', defaultValue: true,
                     description: 'Delete everything at the end. Untick to keep the app running for experiments.')
        string(name: 'CLEANUP_DELAY_MINUTES', defaultValue: '15',
               description: 'Minutes to wait before cleanup, so you can look at the app and Grafana.')
    }

    triggers {
        githubPush()
    }

    options {
        disableConcurrentBuilds()
        timestamps()
        buildDiscarder(logRotator(numToKeepStr: '10'))
    }

    environment {
        DOCKERHUB_USER       = 'amtulmomin'          // DockerHub username
        DOCKERHUB_CREDS      = 'dockerhub'          // Jenkins credential ID
        IMAGE_TAG            = "${BUILD_NUMBER}"
        SERVICES             = 'catalog-service borrow-service frontend'
        COMPOSE_PROJECT_NAME = 'libraryapp-ci'
        COMPOSE_FILES        = '-f docker-compose.yml -f docker-compose.test.yml'
        FRONTEND_PORT        = '8090'               // host port used only during functional tests
    }

    stages {

        // ---------------- 1. Code Fetch ----------------
        stage('Code Fetch') {
            steps {
                checkout scm
                sh '''
                    echo "Repository : $(git config --get remote.origin.url)"
                    echo "Branch     : ${GIT_BRANCH}"
                    echo "Commit     : ${GIT_COMMIT}"
                    echo "Last commit:"; git log -1 --pretty=format:'  %h %an %ad%n  %s' --date=local
                    echo; echo "Git status:"; git status --short --branch
                '''
            }
        }

        // ---------------- 2. Code Build ----------------
        stage('Code Build') {
            agent {
                docker { image 'python:3.12-slim'; reuseNode true }
            }
            steps {
                sh '''
                    set -e
                    for s in $SERVICES; do
                        echo "=== Building $s ==="
                        python -m venv .venv-$s
                        . .venv-$s/bin/activate
                        pip install --quiet --no-cache-dir -r $s/requirements.txt -r $s/requirements-dev.txt
                        python -m compileall -q $s
                        # importing the app catches missing packages and syntax errors early
                        (cd $s && DATABASE_URL=sqlite:////tmp/build-$s.db python -c "import app; print('$s imports OK')")
                        deactivate
                    done
                '''
            }
        }

        // ---------------- 3. Unit Tests ----------------
        stage('Unit Tests') {
            agent {
                docker { image 'python:3.12-slim'; reuseNode true }
            }
            steps {
                sh '''
                    set -e
                    mkdir -p reports
                    for s in $SERVICES; do
                        echo "=== Testing $s ==="
                        . .venv-$s/bin/activate
                        (cd $s && python -m pytest tests -v -p no:cacheprovider --junitxml=../reports/unit-$s.xml)
                        deactivate
                    done
                '''
            }
            post {
                always { junit 'reports/unit-*.xml' }
            }
        }

        // ---------------- 4. Docker Image Creation ----------------
        stage('Docker Images') {
            steps {
                script {
                    docker.withRegistry('https://index.docker.io/v1/', env.DOCKERHUB_CREDS) {
                        for (s in env.SERVICES.split(' ')) {
                            def image = docker.build("${env.DOCKERHUB_USER}/libraryapp-${s}:${env.IMAGE_TAG}", s)
                            image.push()
                            image.push('latest')
                        }
                    }
                }
                sh 'docker images | grep libraryapp'
            }
        }

        // ---------------- 5. Functional Tests (Selenium) ----------------
        stage('Functional Tests') {
            steps {
                sh '''
                    set -e
                    rm -rf functional-tests/reports functional-tests/screenshots
                    mkdir -p functional-tests/reports functional-tests/screenshots
                    export UID_GID="$(id -u):$(id -g)"
                    docker compose $COMPOSE_FILES build tests
                    docker compose $COMPOSE_FILES up --abort-on-container-exit --exit-code-from tests
                '''
            }
            post {
                always {
                    junit allowEmptyResults: true, testResults: 'functional-tests/reports/*.xml'
                    publishHTML(target: [reportName: 'Selenium Functional Report',
                                         reportDir: 'functional-tests/reports',
                                         reportFiles: 'selenium-report.html',
                                         keepAll: true, alwaysLinkToLastBuild: true, allowMissing: true])
                    archiveArtifacts artifacts: 'functional-tests/screenshots/*.png', allowEmptyArchive: true
                    sh 'docker compose $COMPOSE_FILES down -v --remove-orphans || true'
                }
            }
        }

        // ---------------- 6. Kubernetes Deployment ----------------
        stage('Deploy to Kubernetes') {
            steps {
                sh '''
                    set -e
                    bash scripts/deploy.sh
                    bash scripts/smoke-test.sh
                '''
            }
        }

        // ---------------- 7. Monitoring (Prometheus + Grafana) ----------------
        stage('Monitoring') {
            steps {
                sh '''
                    set -e
                    helm repo add prometheus-community https://prometheus-community.github.io/helm-charts || true
                    helm repo update
                    helm upgrade --install monitoring prometheus-community/kube-prometheus-stack \
                        --namespace monitoring --create-namespace \
                        -f monitoring/values.yaml --wait --timeout 10m
                    kubectl apply -f monitoring/servicemonitor.yaml -f monitoring/dashboard-configmap.yaml
                    kubectl get pods -n monitoring
                    bash scripts/port-forward.sh
                    PUBLIC_IP=$(curl -s -m 3 http://checkip.amazonaws.com || echo "<EC2-IP>")
                    echo "LibraryApp : http://$PUBLIC_IP:5000"
                    echo "Grafana    : http://$PUBLIC_IP:3000  (admin / password in monitoring/values.yaml)"
                    echo "Prometheus : http://$PUBLIC_IP:9090"
                '''
            }
        }

        // ---------------- 8. Cleanup ----------------
        stage('Cleanup') {
            when { expression { return params.RUN_CLEANUP } }
            steps {
                echo "Waiting ${params.CLEANUP_DELAY_MINUTES} minutes before cleanup..."
                sleep time: params.CLEANUP_DELAY_MINUTES.toInteger(), unit: 'MINUTES'
                sh 'bash scripts/cleanup.sh'
            }
        }
    }

    post {
        success { echo "Pipeline finished successfully (build ${BUILD_NUMBER})." }
        failure { echo "Pipeline FAILED - later stages were skipped. Check the stage logs above." }
    }
}
