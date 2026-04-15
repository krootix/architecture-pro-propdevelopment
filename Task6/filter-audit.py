#!/usr/bin/env python3
# filter-audit.py
# Фильтрация подозрительных событий из Kubernetes audit.log

import json
import sys
import os
import re
from datetime import datetime

def read_audit_log(file_path):
    """Чтение audit.log файла"""
    events = []
    try:
        with open(file_path, 'r', encoding='utf-8') as f:
            for line in f:
                line = line.strip()
                if line:
                    try:
                        events.append(json.loads(line))
                    except json.JSONDecodeError:
                        continue
    except FileNotFoundError:
        print(f"❌ Ошибка: Файл {file_path} не найден")
        return None
    return events

def is_suspicious(event):
    """Определение подозрительного события"""
    reasons = []

    # Получаем основные поля
    verb = event.get('verb', '')
    resource = event.get('objectRef', {}).get('resource', '')
    subresource = event.get('objectRef', {}).get('subresource', '')
    namespace = event.get('objectRef', {}).get('namespace', '')
    response_code = event.get('responseStatus', {}).get('code', 0)
    user = event.get('user', {}).get('username', '')

    # 1. Доступ к secrets
    if resource == 'secrets' and verb in ['get', 'list', 'watch']:
        reasons.append(f"доступ к secrets ({verb})")

    # 2. Создание привилегированных подов
    if resource == 'pods' and verb == 'create':
        # Проверяем наличие privileged контейнера
        request_obj = event.get('requestObject', {})
        containers = request_obj.get('spec', {}).get('containers', [])
        for container in containers:
            if container.get('securityContext', {}).get('privileged'):
                reasons.append("создание привилегированного пода")
                break

    # 3. kubectl exec в подах
    if subresource == 'exec' and verb == 'create':
        reasons.append(f"exec в поде {namespace}/{event.get('objectRef', {}).get('name', '')}")

    # 4. Создание RoleBinding/ClusterRoleBinding
    if resource in ['rolebindings', 'clusterrolebindings'] and verb in ['create', 'update', 'patch']:
        role_ref = event.get('requestObject', {}).get('roleRef', {}).get('name', '')
        reasons.append(f"{verb} {resource} с ролью {role_ref}")

    # 5. Ошибки авторизации
    if response_code in [401, 403]:
        reasons.append(f"ошибка авторизации ({response_code})")

    # 6. Создание ServiceAccount
    if resource == 'serviceaccounts' and verb == 'create':
        reasons.append(f"создание ServiceAccount {event.get('objectRef', {}).get('name', '')}")

    # 7. Удаление ресурсов
    if verb == 'delete':
        reasons.append(f"удаление {resource} {event.get('objectRef', {}).get('name', '')}")

    return reasons

def extract_suspicious_events(events):
    """Извлечение подозрительных событий"""
    suspicious = []
    for event in events:
        reasons = is_suspicious(event)
        if reasons:
            # Формируем компактное представление события
            suspicious.append({
                "timestamp": event.get('stageTimestamp', ''),
                "user": event.get('user', {}).get('username', 'unknown'),
                "userAgent": event.get('userAgent', ''),
                "verb": event.get('verb', ''),
                "resource": event.get('objectRef', {}).get('resource', ''),
                "namespace": event.get('objectRef', {}).get('namespace', ''),
                "name": event.get('objectRef', {}).get('name', ''),
                "subresource": event.get('objectRef', {}).get('subresource', ''),
                "responseCode": event.get('responseStatus', {}).get('code', 0),
                "impersonatedUser": event.get('impersonatedUser', {}).get('username', ''),
                "reasons": reasons,
                # Сохраняем полное событие для детального анализа
                "fullEvent": event
            })
    return suspicious

def save_results(suspicious_events, output_file):
    """Сохранение результатов в JSON файл"""
    # Убираем fullEvent для основного вывода (опционально)
    output_events = []
    for event in suspicious_events:
        output_event = event.copy()
        output_event.pop('fullEvent', None)  # Убираем полное событие для чистоты
        output_events.append(output_event)

    with open(output_file, 'w', encoding='utf-8') as f:
        json.dump(output_events, f, ensure_ascii=False, indent=2)

def print_summary(suspicious_events, total_events):
    """Вывод краткой статистики"""
    print("\n" + "="*60)
    print("📊 Результаты фильтрации")
    print("="*60)
    print(f"📁 Всего событий в audit.log: {total_events}")
    print(f"⚠️  Подозрительных событий: {len(suspicious_events)}")

    if suspicious_events:
        print("\n📋 Типы обнаруженных событий:")
        reasons_count = {}
        for event in suspicious_events:
            for reason in event['reasons']:
                reasons_count[reason] = reasons_count.get(reason, 0) + 1

        for reason, count in reasons_count.items():
            print(f"   - {reason}: {count}")

        print("\n🔍 Первые 5 подозрительных событий:")
        for i, event in enumerate(suspicious_events[:5]):
            print(f"\n   [{i+1}] {event['timestamp']}")
            print(f"       Пользователь: {event['user']}")
            if event['impersonatedUser']:
                print(f"       Impersonated: {event['impersonatedUser']}")
            print(f"       Действие: {event['verb']} {event['resource']} {event['name']}")
            print(f"       Причины: {', '.join(event['reasons'])}")
            print(f"       Код: {event['responseCode']}")
    else:
        print("\n✅ Подозрительных событий не обнаружено")

def main():
    print("="*60)
    print("🔍 Фильтрация Kubernetes Audit Log")
    print("="*60)

    # Параметры
    input_file = "audit.log"
    output_file = "audit-extract.json"

    # Проверка аргументов командной строки
    if len(sys.argv) > 1:
        input_file = sys.argv[1]
    if len(sys.argv) > 2:
        output_file = sys.argv[2]

    # Чтение лога
    print(f"\n📖 Чтение файла: {input_file}")
    events = read_audit_log(input_file)

    if events is None:
        sys.exit(1)

    print(f"   Найдено событий: {len(events)}")

    # Фильтрация
    print("\n🔎 Поиск подозрительных событий...")
    suspicious_events = extract_suspicious_events(events)

    # Сохранение результатов
    save_results(suspicious_events, output_file)
    print(f"\n💾 Результаты сохранены в: {output_file}")

    # Вывод статистики
    print_summary(suspicious_events, len(events))

    return 0

if __name__ == "__main__":
    sys.exit(main())