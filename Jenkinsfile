pipeline {
  agent any
  environment {
    TARGET   = 'target'
    SSH_OPTS = '-o BatchMode=yes -o StrictHostKeyChecking=yes -o IdentitiesOnly=yes'
  }
  stages {
    stage('Build') {
      steps {
        sh 'export PATH=$PATH:/usr/local/go/bin && go version && CGO_ENABLED=0 go build -o main main.go'
      }
    }
    stage('Deploy') {
      steps {
        withCredentials([sshUserPrivateKey(credentialsId: 'target-ssh',
                          keyFileVariable: 'SSH_KEY', usernameVariable: 'SSH_USER')]) {
          sh '''
            scp $SSH_OPTS -i "$SSH_KEY" main deploy/myapp.service deploy/remote-install.sh "$SSH_USER@$TARGET:/tmp/"
            ssh $SSH_OPTS -i "$SSH_KEY" "$SSH_USER@$TARGET" 'bash /tmp/remote-install.sh'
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
}
