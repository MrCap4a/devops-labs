#!/bin/bash
echo "Пользователь: $(whoami)"
echo "Дата и время: $(date)"
echo "Имя компьютера: $(hostname)"
echo "Свободное место на диске:"
df -h .
