## Part 1. Настройка gitlab-runner ##  
**Установка gitlab-runner**  
Для установки, официальная документация GitLab рекомендует использовать репозиторий:  
`curl -L "https://packages.gitlab.com/install/repositories/runner/gitlab-runner/script.deb.sh" | sudo bash`  
эта команда позволяет получить самую новую, свежую версию GitLab Runner.  
После этого установка командой: `sudo apt install gitlab-runner`  
![Gitlab Runner](./img/gitlab-runner_install.png)  
Теперь нужно связать его с репозиторием. Для этого запустить регистрацию  
`sudo gitlab-runner register`  
![Gitlab Runner](./img/gitlab-runner_register.png)  
Во время регистрации необходимо заполнить данные:  
- Enter the GitLab instance URL (for example, https://gitlab.com/).  
Требуется ввести адрес сервера GitLab. Координатор — это центральный сервер, который раздает задания всем раннерам.  
**Взял ссылку со страницы проекта на платформе**  
- Enter the registration token:  
Это секретный пароль (Registration Token), который доказывает, что права на регистрацию раннера именно в этом конкретном проекте (или группе) на GitLab.  
**Токен там же на странице проекта**  
- Enter a description for the runner:  
Описание для раннера. Понятное имя, отображаемое в списке раннеров в GitLab  
**dorothag_DO6**   
- Enter tags for the runner (comma-separated):  
Список тегов, которые определяют "специализацию" раннера. Эти же теги должны прсутсовать в файле .gitlab-ci.yml  
**build,test,deploy**  
- Enter optional maintenance note for the runner:  
Это необязательное поле для любых заметок о раннере.  
**VM on Education Station**  
- Enter an executor: virtualbox, docker, docker-windows, docker-autoscaler, instance, shell, parallels, docker+machine, kubernetes, custom, ssh:  
Исполнитель определяет, КАК именно раннер будет запускать твои скрипты из .gitlab-ci.yml.  
shell — Самый простой. Скрипты выполняются прямо в командной оболочке (bash) твоей Ubuntu-машины под пользователем gitlab-runner.  
**shell**  

## Part 2. Сборка ##  
Необходимо написать **CI** этап, для сборки приложения из папки code-samples.  
Для этого у нас есть файл исходного кода `code-samples/main.c` и `code-samples/Makefile` для компиляции и сборки.  
Создать файл **.gitlab-ci.yml** в корне проекта, после комита и отправки на сервер, GitLab автоматически запустит pipeline.  
Содержимое файла .gitlab-ci.yml:  
```
stages:
  - build

build-app:
  stage: build
  tags:
    - build
  script:
    - cd code-samples
    - make
  artifacts:
    name: "build-DO"
    paths:
      - code-samples/DO
    expire_in: 30 days
```  
- **stages**: — определяем список этапов на этом этапе - **сборка**.  
- **tags**: — теги, должны совпадать с теми что указаны при регистрации **build**.  
- **script**: — команды для сборки: перейти в code-samples и запускаем **make**.  
- **artifacts**: — GitLab сохранит бинарник DO, собранный в этой папке.  
    **name**: — имя архива с артефактами.  
    **paths**: — путь к файлам/директориям, которые необходимо сохранить.  
    **expire_in**: 30 days — срок хранения полученного архива.  

Для того что бы runner отработал, на вм должны быть установленны требуемые инструменты, в моем случае **make** и **gcc** что бы блок script выполнился.  
На скриншоте видно что build выполнился, об этом так же есть информация в логе gitlab-runner на ВМ:  
![Gitlab Runner](./img/build_app.png)  

## Part 3. Тест кодстайла ##  
Для проверки стилистики, используется **clang-format** котоырй так же должен быть установлен на ВМ.  
В файл **.gitlab-ci.yml** добавить блок style-test и этап **style**:  
```
style-test:
  stage: style
  tags:
    - test
  script: 
    - cd code-samples
    - echo "Checking code style with clang-format..."
    - |
      set -e
      clang-format *.c -n -Werror --style=../linters/linters/.clang-format
      echo "Code style check passed!"
```  
`set -e` позволит "зафейлить" пайплайн в случае ошибки, если clangformat вернет ненулевой результат.  
А так же, пусть кодстайл запускается еще до сборки проекта, что позволит не собирать проект если его код не прошел проверку:  
```
stages:
  - style
  - build
```

При первой проверке файла `code-samples/main.c` выявлены ошибки и пайплайн был остановлен:  
![Gitlab Runner](./img/codestyle_fail.png)  
После исправлений обе стадии отработали корректно:  
![Gitlab Runner](./img/codestyle_2.png)  
Вывод стадии **style**  
![Gitlab Runner](./img/stage_codestyle.png)  
Вывод стадии **build**  
![Gitlab Runner](./img/stage_build-after-style.png)  

## Part 4. Тесты ##  
Интеграционные тесты — это тесты, которые проверяют работы программы целиком.  
Для добавления тестов создал bash-скрипт `scripts/integration-tests.sh`  
В ходе скрипта подаются различные аргумента, и сравнивается ожидаемый вывод с фактическим. Таким образом проверить:  
- корректные аргументы (1–6)  
- граничные/неправильные числа (0, 7)  
- отрицательные числа и не числа (ade, -13)  
- лишние/отсутствующие аргументы (можно добавить тест с пустым $1)  

Если один из тестов провалился скрипт прекращает свою работу, и пайплайн проваливается.  
В файл **.gitlab-ci.yml** добавить блок integration-testing и этап **test**:  
```
integration-testing:
  stage: test
  tags: 
    - test
  needs: ["style-test", "build-app"]
  script:
    - set -e
    - cd ./scripts/
    - bash ./integration-tests.sh 
    - echo "Integration tests passed!"
```
блок **needs** указывает на зависимость от выполнения проверки стилистики и сборки. Если эти стадии не выполнились интеграционные тесты не будут запускаться.  
После отправки в репозиторий проверить выполнение:  
Все три стадии успешно выполнены  
![Gitlab Runner](./img/pipelines_part4.png)  
![Gitlab Runner](./img/pipelines_part4-1.png)  

Вывод интеграционных тестов:  
![Gitlab Runner](./img/integration-testing.png)  

## Part 5. Этап деплоя ##  
Нужно поднять вторуб ВМ, и выдать ей статические настроки сети. Можно путем редактирования **netpan**. После того как адрес машины постоянный и известный можно переходить в этапу копирования файлов.  
Для переноса артефактов (файла полученного после этапа сборки) необходимо написать bash-скрипт.  
`scp` - позволяет копировать файлы с одной машины на другую, используя SSH. Но для автоматизации необходимо настроить аутентификацию с помощью ключа, а не пароля.  
Для этого необходимо сгенерировать SSH ключ на машине с gitlab-runner и скопировать его на вторую ВМ в файл: `~/.ssh/authorized_keys`  

Скрипт `scripts/project-transfer.sh` проверяет есть ли файл после этапа сборки (DO) после этого используя **scp** копирует его на вм, в домашнюю диррикторию.  
Когда файл скопирован, нужно переместить его в указанную **/usr/local/bin/** для этого требуеются права sudo, но они запрашивают пароль, потому для пользователя нужно добавить строку в **/etc/sudoers**, которая будет позволять выполнить перемещения без запроса пароля.  
![Gitlab CD](./img/sudoers.png)  
Код готового скрипта:  
```
!/bin/bash
if [[ ! -f "./code-samples/DO" ]]; then
    echo "File not found"
    exit 1
fi
scp ./code-samples/DO dorothag@<ip>:~
ssh dorothag@<ip> "sudo mv ~/DO /usr/local/bin/DO"
ssh dorothag@<ip> "if [[ -f /usr/local/bin/DO ]]; then echo 'Deploy successful: /usr/local/bin/DO exists'; else echo 'Deploy failed: file not found'; exit 1; fi"
```

А так же добавить этап в **gitlab-ci.yml**  
```
deploy-on-server: 
  stage: deploy
  tags: 
    - deploy
  needs: ["integration-testing"] 
  when: manual
  script:
     - echo "Deploying project...."
     - set -e 
     - bash ./scripts/project-transger.sh 
     - echo "Deploy done!"
```
Указав в зависимости **integration-testing** и **when: manual**  позволяет запускать пайплайн вручную.   
![Gitlab Runner](./img/deploy_waiting.png)  
на скриншоте видно, что выполнились этапы: првоерка стилистики, сборка, и тесты. И теперь ожидают ручного запуска, деплоя.  
![Gitlab Runner](./img/deploy_waiting-2.png)  
![Gitlab Runner](./img/deploy-stage_done.png)    
Итоговый файл **.gitlab-ci.yml** выглядит так:  
```
stages:
  - style
  - build
  - test
  - deploy

build-app:
  stage: build
  tags:
    - build
  script:
    - cd code-samples
    - make
  artifacts:
    name: "build-$CI_COMMIT_SHORT_SHA"
    paths:
      - code-samples/DO
    expire_in: 30 days

style-test:
  stage: style
  tags:
    - test
  script: 
    - cd code-samples
    - echo "Checking code style with clang-format..."
    - |
      set -e
      clang-format *.c -n -Werror -style=file:../linters/.clang-format
      echo "Code style check passed!"

integration-testing:
  stage: test
  tags: 
    - test
  needs: ["style-test", "build-app"]
  script:
    - set -e
    - cd ./scripts/
    - bash ./integration-tests.sh 
    - echo "Integration tests passed!"

deploy-on-server: 
  stage: deploy
  tags: 
    - deploy
  needs: ["integration-testing", "build-app"] 
  when: manual
  script:
     - echo "Deploying project...."
     - set -e 
     - bash ./scripts/project-transfer.sh 
     - echo "Deploy done!"
```

## Part 6.  Уведомления в телеграм ##  
Первым этапом необходимо создать телеграм-бота. Для этого воспользоваться ботом `@botfather`  
![tg botfather](./img/botfather_new-bot.png)  
Указав имя и url для бота.  
![tg botfather](./img/botfather_bot-token.png)    
Для отправки сообщени й соданный бот, необходимо несколько парамметров:  
- **Токен бота** — это уникальный ключ, который одновременно служит и адресом бота, и паролем  
- **Chat ID** — это уникальный числовой идентификатор чата (беседы), в который бот будет отправлять сообщения.  
Для получения ID необходимо отправить сообщение в чат бота. И найти id через API.  
После этого написать скрипт по отправке сообщений в созданный бот `src/notify.sh`:  
```
#!/bin/bash
BOT_TOKEN="<BOT_TOKEN>"
CHAT_ID="<CHAT_ID>"
STATUS=$1

MESSAGE="⚙️ [PIPELINE REPORT]
      Project: $CI_PROJECT_NAME
      Branch: $CI_COMMIT_REF_NAME
      Result: $STATUS"


curl -s -X POST https://api.telegram.org/bot$BOT_TOKEN/sendMessage \
  -d chat_id=$CHAT_ID \
  -d text="$MESSAGE"
```
На данный момент при возникновении любой ошибки пайплайн "фэйлится", потому необходимо отредактировать файл **.gitlab-ci.yml**  
Добавить стадии `ci-notify` и `cd-notify`, одна будет отчевать за уведомления об этапе CI, а вторая CD.  
Для реализации успешных и провальных событий использовать **when: on_success** для успешного и **when: on_failure** дл ошибочного:  
```
ci-notify-tg-success:
  stage: ci-notify
  tags:
    - build
  needs:
    - integration-testing
  when: on_success
  script:
   - bash ./src/notify.sh "✅ CI этап прошел успешно"
      
ci-notify-fail:
  stage: ci-notify
  tags:
    - build
  when: on_failure
  script:
    - bash ./src/notify.sh "❌ Ошибка на CI этапе"
```
Для уведомлений по этапу деплоя, проверять артефакт созданный в этапе deploy. И в зависимости от результата отправлять уведомление:  
```
deploy-on-server: 
  stage: deploy
  tags: 
    - deploy
  needs: ["integration-testing", "build-app"] 
  when: manual
  script:
     - echo "Deploying project...."
     - set -e 
     - bash ./src/project-transfer.sh 
     - echo "Deploy done!"
     - echo "success" > deploy_status.txt
  artifacts:
    paths:
      - deploy_status.txt
    expire_in: 1 hour

  
cd-notify-tg:
  stage: cd-notify
  tags:
    - deploy
  needs:
    - deploy-on-server
  when: on_success
  script:
    - |
      STATUS=$(cat deploy_status.txt 2>/dev/null || echo "failed")
      if [[ "$STATUS" == "success" ]]; then
      bash ./src/notify.sh "✅ CD этап прошел успешно"
      else
      bash ./src/notify.sh "❌ Ошибка на CD этапе"
      fi
```
Получаю уведомления в телеграмм:  
![Notification](./img/ci-cd_notify-success.png)  
После теста испортил стиль кода, что бы зафелить этап code-style, а в скрипте деплоя изменил адрес что бы спровоцировать ошибку:  
![Notification](./img/ci-cd_notifycation_filed-CD.png)  
Ошибка деплоя.  
![Notification](./img/ci-cd_notifycation_filed-CI.png) 
Ошибка в стиле кода, уведомление о провале CI. 


## ИТОГОВЫЙ ФАЙЛ .gitlab-ci.yml ##  
![gitlab-ci file](./img/gitlab-ci.png) 



