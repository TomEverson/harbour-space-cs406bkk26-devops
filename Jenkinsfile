pipeline {
  agent any
  environment {
    // ttl.sh is anonymous: no login needed, and the tag is the image's lifetime.
    // The build number is in the name so every build gets its own image.
    IMAGE = "ttl.sh/tomeverson-cs406-app-${BUILD_NUMBER}:24h"
  }
  stages {
    stage('Build image') {
      steps {
        sh 'docker build -t "$IMAGE" .'
      }
    }
    stage('Push image') {
      steps {
        sh 'docker push "$IMAGE"'
      }
    }
    stage('Deploy to Kubernetes') {
      steps {
        withKubeConfig([credentialsId: 'k8s-token', serverUrl: 'https://kubernetes:6443', namespace: 'default']) {
          // Most Pod fields are immutable, so replace the Pod instead of patching it.
          sh '''
            set -e
            kubectl apply -f k8s/service.yaml
            kubectl delete pod myapp --ignore-not-found --timeout=60s
            sed "s|IMAGE_PLACEHOLDER|$IMAGE|" k8s/pod.yaml | kubectl apply -f -
          '''
        }
      }
    }
    stage('Health check') {
      steps {
        withKubeConfig([credentialsId: 'k8s-token', serverUrl: 'https://kubernetes:6443', namespace: 'default']) {
          // Jenkins is outside the Pod network, so reach the Pod through the API server's proxy.
          sh '''
            if ! kubectl wait --for=condition=Ready pod/myapp --timeout=120s; then
              kubectl describe pod myapp
              kubectl logs myapp || true
              exit 1
            fi
            kubectl get pod myapp -o wide
            kubectl get --raw /api/v1/namespaces/default/pods/myapp:4444/proxy/ | grep '"Name": *"Hello"'
          '''
        }
      }
    }
  }
  post {
    always {
      // keep the Jenkins disk from filling up with old build tags
      sh 'docker rmi "$IMAGE" || true'
    }
  }
}
