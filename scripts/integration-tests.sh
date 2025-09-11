#!/bin/bash

if [[ ! -f "../code-samples/DO" ]]; then
    echo "File not found"
    exit 1
fi

cd ../code-samples/ || exit 1

# Ассоциативный массив: ключ = аргумент, значение = ожидаемый вывод
declare -A tests
tests=(
    [1]="Learning to Linux"
    [2]="Learning to work with Network"
    [3]="Learning to Monitoring"
    [4]="Learning to extra Monitoring"
    [5]="Learning to Docker"
    [6]="Learning to CI/CD"
    [0]="Bad number!"
    [7]="Bad number!"
    ["-13"]="Bad number!"
    ["ade"]="Bad number!"
)

# Тестируем все кейсы из массива
for arg in "${!tests[@]}"; do
    expected="${tests[$arg]}"
    output=$("./DO" "$arg")
    status=$?
    
    if [[ "$output" == "$expected" ]]; then
        echo "Test with argument '$arg' passed (output: '$output', code: $status)"
    else
        echo "Test with argument '$arg' FAILED"
        exit 1;
    fi
done

# Тест без аргументов
output=$("./DO")
status=$?
expected="Bad number of arguments!"
if [[ "$output" == "$expected" ]]; then
    echo "Test with no arguments passed (output: '$output', code: $status)"
else
    echo "Test with argument '$arg' FAILED"
    exit 1;
fi

# Тест с лишними аргументами
output=$("./DO" 1 2)
status=$?
expected="Bad number of arguments!"
if [[ "$output" == "$expected" ]]; then
    echo "Test with extra arguments passed (output: '$output', code: $status)"
else
    echo "Test with argument '$arg' FAILED"
    exit 1;
fi
