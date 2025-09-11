#!/bin/bash
set -e
if [[ ! -f "./code-samples/DO" ]]; then
    echo "File not found"
    exit 1
fi

scp ./code-samples/DO dorothag@<ADDRESS_VM>:~
ssh dorothag@<ADDRESS_VM> "sudo mv ~/DO /usr/local/bin/DO"
ssh dorothag@<ADDRESS_VM> "if [[ -f /usr/local/bin/DO ]]; then echo 'Deploy successful: /usr/local/bin/DO exists'; else echo 'Deploy failed: file not found'; exit 1; fi"