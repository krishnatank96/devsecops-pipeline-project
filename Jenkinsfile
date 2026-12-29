// ============================================================
// Jenkins Declarative Pipeline - DevSecOps CI/CD
//
// Stages:
//   1. Checkout        - pull code from Git
//   2. Build           - install dependencies
//   3. Test            - run unit tests (pytest)
//   4. SonarQube Scan  - static code analysis (SAST)
//   5. Quality Gate    - fail pipeline if code quality is poor
//   6. Docker Build    - build the container image
//   7. Trivy Scan      - scan image for known vulnerabilities
//   8. Push Image      - push to Docker Hub
//   9. Deploy to K8s   - kubectl apply + rolling update
//
// Jenkins setup needed (see README):
//   Plugins: Pipeline, Docker Pipeline, SonarQube Scanner, Kubernetes CLI
//   Credentials: "dockerhub-creds" (username/password),
//                "kubeconfig" (secret file),
//                SonarQube server named "SonarQube" in Manage Jenkins
// ============================================================

pipeline {
    agent any

    environment {
        // Change DOCKERHUB_USER to your Docker Hub username.
        DOCKERHUB_USER = 'krishnatank96'
        IMAGE_NAME     = "${DOCKERHUB_USER}/devsecops-app"
        // Tag every image with the Jenkins build number (traceability).
        IMAGE_TAG      = "${BUILD_NUMBER}"
        K8S_NAMESPACE  = 'devsecops'
    }

    stages {

        stage('Checkout') {
            steps {
                checkout scm
            }
        }

        stage('Build') {
            steps {
                sh '''
                    python3 -m venv venv
                    . venv/bin/activate
                    pip install --upgrade pip
                    pip install -r app/requirements.txt pytest
                '''
            }
        }

        stage('Test') {
            steps {
                sh '''
                    . venv/bin/activate
                    pytest app/tests/ -v
                '''
            }
        }

        stage('SonarQube Scan') {
            steps {
                // SAST: static analysis for bugs, vulnerabilities, code smells.
                withSonarQubeEnv('SonarQube') {
                    sh 'sonar-scanner -Dsonar.projectKey=devsecops-app'
                }
            }
        }

        stage('Quality Gate') {
            steps {
                // Wait for SonarQube result; abort if quality gate fails.
                timeout(time: 5, unit: 'MINUTES') {
                    waitForQualityGate abortPipeline: true
                }
            }
        }

        stage('Docker Build') {
            steps {
                sh "docker build -t ${IMAGE_NAME}:${IMAGE_TAG} -t ${IMAGE_NAME}:latest ."
            }
        }

        stage('Trivy Image Scan') {
            steps {
                // Scan the image for known CVEs. Fail the pipeline
                // if HIGH or CRITICAL vulnerabilities are found.
                sh """
                    trivy image --exit-code 1 --severity HIGH,CRITICAL \
                        --no-progress ${IMAGE_NAME}:${IMAGE_TAG}
                """
            }
        }

        stage('Push Image') {
            steps {
                withCredentials([usernamePassword(
                    credentialsId: 'dockerhub-creds',
                    usernameVariable: 'DOCKER_USER',
                    passwordVariable: 'DOCKER_PASS')]) {
                    sh '''
                        echo "$DOCKER_PASS" | docker login -u "$DOCKER_USER" --password-stdin
                        docker push ${IMAGE_NAME}:${IMAGE_TAG}
                        docker push ${IMAGE_NAME}:latest
                        docker logout
                    '''
                }
            }
        }

        stage('Deploy to Kubernetes') {
            steps {
                withCredentials([file(credentialsId: 'kubeconfig', variable: 'KUBECONFIG')]) {
                    sh '''
                        kubectl apply -f k8s/namespace.yaml
                        kubectl apply -f k8s/configmap.yaml
                        kubectl apply -f k8s/deployment.yaml
                        kubectl apply -f k8s/service.yaml
                        # Rolling update to the image built in THIS pipeline run.
                        kubectl set image deployment/devsecops-app \
                            app=${IMAGE_NAME}:${IMAGE_TAG} -n ${K8S_NAMESPACE}
                        # Wait until the rollout is healthy, fail if not.
                        kubectl rollout status deployment/devsecops-app \
                            -n ${K8S_NAMESPACE} --timeout=120s
                    '''
                }
            }
        }
    }

    post {
        success {
            echo "Pipeline SUCCESS: ${IMAGE_NAME}:${IMAGE_TAG} deployed to Kubernetes."
        }
        failure {
            echo 'Pipeline FAILED: check the stage logs above.'
        }
        always {
            // Clean up local images to save disk on the Jenkins agent.
            sh "docker rmi ${IMAGE_NAME}:${IMAGE_TAG} ${IMAGE_NAME}:latest || true"
        }
    }
}
