pipeline {
  agent any
  environment {
    // TODO: set to your Docker Hub username (Docker ID)
    DOCKER_ID = 'CHANGE_ME'
    IMAGE     = "docker.io/${DOCKER_ID}/cs406-app:${BUILD_NUMBER}"
    TARGET    = 'docker'
    SSH_OPTS  = '-o BatchMode=yes -o StrictHostKeyChecking=yes -o IdentitiesOnly=yes'
  }
  stages {
    stage('Build image') {
      steps {
        sh 'docker build -t "$IMAGE" .'
      }
    }
    stage('Push image') {
      steps {
        withCredentials([usernamePassword(credentialsId: 'dockerhub',
                          usernameVariable: 'HUB_USER', passwordVariable: 'HUB_TOKEN')]) {
          sh '''
            set +x
            printf '%s' "$HUB_TOKEN" | docker login --username "$HUB_USER" --password-stdin
            docker push "$IMAGE"
            docker logout
          '''
        }
      }
    }
    stage('Deploy') {
      steps {
        withCredentials([sshUserPrivateKey(credentialsId: 'target-ssh',
                          keyFileVariable: 'SSH_KEY', usernameVariable: 'SSH_USER')]) {
          sh '''
            ssh $SSH_OPTS -i "$SSH_KEY" "$SSH_USER@$TARGET" "
              set -e
              docker pull $IMAGE
              docker rm -f cs406-app 2>/dev/null || true
              docker run -d --name cs406-app --restart unless-stopped -p 4444:4444 $IMAGE
            "
          '''
        }
      }
    }
    stage('Health check') {
      steps {
        sh '''
          for i in $(seq 1 15); do
            if curl -fsS --max-time 3 http://$TARGET:4444/ | grep -q '"Name": *"Hello"'; then
              echo "healthy"; exit 0
            fi
            echo "attempt $i failed, retrying"; sleep 2
          done
          exit 1
        '''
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
