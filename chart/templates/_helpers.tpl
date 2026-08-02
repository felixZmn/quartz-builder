{{/*
Expand the name of the chart.
*/}}
{{- define "obsidian-quartz.name" -}}
{{- default .Chart.Name .Values.nameOverride | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Create a default fully qualified app name.
*/}}
{{- define "obsidian-quartz.fullname" -}}
{{- if .Values.fullnameOverride }}
{{- .Values.fullnameOverride | trunc 63 | trimSuffix "-" }}
{{- else }}
{{- $name := default .Chart.Name .Values.nameOverride }}
{{- if contains $name .Release.Name }}
{{- .Release.Name | trunc 63 | trimSuffix "-" }}
{{- else }}
{{- printf "%s-%s" .Release.Name $name | trunc 63 | trimSuffix "-" }}
{{- end }}
{{- end }}
{{- end }}

{{/*
Create chart name and version as used by the chart label.
*/}}
{{- define "obsidian-quartz.chart" -}}
{{- printf "%s-%s" .Chart.Name .Chart.Version | replace "+" "_" | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Common labels
*/}}
{{- define "obsidian-quartz.labels" -}}
helm.sh/chart: {{ include "obsidian-quartz.chart" . }}
{{ include "obsidian-quartz.selectorLabels" . }}
{{- if .Chart.AppVersion }}
app.kubernetes.io/version: {{ .Chart.AppVersion | quote }}
{{- end }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- with .Values.commonLabels }}
{{ toYaml . }}
{{- end }}
{{- end }}

{{/*
Selector labels
*/}}
{{- define "obsidian-quartz.selectorLabels" -}}
app.kubernetes.io/name: {{ include "obsidian-quartz.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
{{- end }}

{{/*
Service account name
*/}}
{{- define "obsidian-quartz.serviceAccountName" -}}
{{- if .Values.serviceAccount.create }}
{{- default (include "obsidian-quartz.fullname" .) .Values.serviceAccount.name }}
{{- else }}
{{- default "default" .Values.serviceAccount.name }}
{{- end }}
{{- end }}

{{/*
PVC name
*/}}
{{- define "obsidian-quartz.pvcName" -}}
{{- if .Values.persistence.existingClaim }}
{{- .Values.persistence.existingClaim }}
{{- else }}
{{- include "obsidian-quartz.fullname" . }}-site
{{- end }}
{{- end }}

{{/*
Mega secret name
*/}}
{{- define "obsidian-quartz.megaSecretName" -}}
{{- if .Values.mega.existingSecret }}
{{- .Values.mega.existingSecret }}
{{- else }}
{{- include "obsidian-quartz.fullname" . }}-mega
{{- end }}
{{- end }}

{{/*
Builder image
*/}}
{{- define "obsidian-quartz.builderImage" -}}
{{- printf "%s:%s" .Values.image.builder.repository (.Values.image.builder.tag | toString) }}
{{- end }}

{{/*
Nginx image
*/}}
{{- define "obsidian-quartz.nginxImage" -}}
{{- printf "%s:%s" .Values.image.nginx.repository (.Values.image.nginx.tag | toString) }}
{{- end }}

{{/*
Required pod affinity so CronJob lands on the same node as nginx (RWO PVC).
*/}}
{{- define "obsidian-quartz.builderAffinityRequired" -}}
{{- if .Values.affinity.colocateBuilderWithServer }}
affinity:
  podAffinity:
    requiredDuringSchedulingIgnoredDuringExecution:
      - labelSelector:
          matchLabels:
            {{- include "obsidian-quartz.selectorLabels" . | nindent 12 }}
            app.kubernetes.io/component: server
        topologyKey: kubernetes.io/hostname
{{- end }}
{{- end }}

{{/*
Preferred affinity for the install hook (nginx may not exist yet on first install).
*/}}
{{- define "obsidian-quartz.builderAffinityPreferred" -}}
{{- if .Values.affinity.colocateBuilderWithServer }}
affinity:
  podAffinity:
    preferredDuringSchedulingIgnoredDuringExecution:
      - weight: 100
        podAffinityTerm:
          labelSelector:
            matchLabels:
              {{- include "obsidian-quartz.selectorLabels" . | nindent 14 }}
              app.kubernetes.io/component: server
          topologyKey: kubernetes.io/hostname
{{- end }}
{{- end }}

{{/*
Shared builder container env + mounts used by CronJob and initial Job.
*/}}
{{- define "obsidian-quartz.builderEnv" -}}
- name: MEGA_FOLDER_URL
  valueFrom:
    secretKeyRef:
      name: {{ include "obsidian-quartz.megaSecretName" . }}
      key: {{ .Values.mega.secretKey }}
- name: SKIP_PLUGIN_INSTALL
  value: {{ .Values.cronjob.skipPluginInstall | quote }}
{{- with .Values.cronjob.extraEnv }}
{{ toYaml . }}
{{- end }}
{{- end }}
