# ADR-007 — Telemetria, popularidade e privacidade

**Status:** Aceito (28/11/2026)

## Contexto

O plano pede "canais populares", "mais bem avaliados" e "monitoramento de desempenho", mas não define de onde vêm esses dados. Popularidade exige uso agregado; telemetria não pode expor usuários.

## Decisão

- **Rankings:** `popularity_score` é calculado no servidor a partir de contagens agregadas de reproduções por canal em janelas de 7 e 30 dias, expostas via view/RPC do Supabase. "Mais bem avaliados" usa a média de `ratings`. Dados individuais nunca entram no catálogo.
- **Telemetria:** Firebase Crashlytics + Analytics, decisão tomada na Fase 0, com eventos de reprodução: início, primeiro frame, troca de fonte, erro, duração. A inicialização degrada sem quebrar o app quando o projeto Firebase ainda não está configurado.
- **Privacidade:** nenhum evento contém PII, e-mail, `user_id` ou histórico individual; identificadores de canal são públicos. A política de privacidade descreve essa coleta.
- **KPIs mínimos:** taxa de sucesso de playback, tempo até primeiro frame, crash-free users e percentual de streams ativos.

## Consequências

- Rankings confiáveis sem misturar catálogo e comunidade.
- Exige pipeline leve de eventos e acompanhamento dos KPIs.
- Coleta limitada reduz risco de conformidade, mas precisa ser refletida no "Data safety" da Play Store.

## Alternativas consideradas

- **Popularidade local (contador no dispositivo):** enviesada e não agregável.
- **Rankings manuais/curadoria editorial:** não escala e não reflete uso real.
- **Sentry:** considerado na Fase 0, mas preterido em favor da integração Firebase já prevista no ecossistema do time.
