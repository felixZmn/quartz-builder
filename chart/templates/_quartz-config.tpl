{{/*
Render quartz.config.yaml: full override, or default file with value substitutions.
*/}}
{{- define "obsidian-quartz.quartzConfig" -}}
{{- if .Values.quartz.configOverride }}
{{- .Values.quartz.configOverride }}
{{- else }}
{{- $cfg := .Files.Get "quartz.config.default.yaml" }}
{{- $cfg = $cfg | replace "pageTitle: Digital Garden" (printf "pageTitle: %s" .Values.quartz.pageTitle) }}
{{- $cfg = $cfg | replace "pageTitleSuffix: \"\"" (printf "pageTitleSuffix: %s" (.Values.quartz.pageTitleSuffix | quote)) }}
{{- $cfg = $cfg | replace "baseUrl: notes.example.com" (printf "baseUrl: %s" .Values.quartz.baseUrl) }}
{{- $cfg = $cfg | replace "locale: en-US" (printf "locale: %s" .Values.quartz.locale) }}
{{- $cfg = $cfg | replace "enableSPA: true" (printf "enableSPA: %v" .Values.quartz.enableSPA) }}
{{- $cfg = $cfg | replace "enablePopovers: true" (printf "enablePopovers: %v" .Values.quartz.enablePopovers) }}
{{- /* Replace ignorePatterns block when custom list provided */}}
{{- if .Values.quartz.ignorePatterns }}
{{- $ignore := "  ignorePatterns:\n" }}
{{- range .Values.quartz.ignorePatterns }}
{{- $ignore = print $ignore "    - " . "\n" }}
{{- end }}
{{- $cfg = regexReplaceAll "(?m)^  ignorePatterns:\\n(?:    - .*\\n)+" $cfg $ignore }}
{{- end }}
{{- $cfg }}
{{- end }}
{{- end }}
