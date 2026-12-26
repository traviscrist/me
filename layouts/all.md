# {{ .Title }}

{{ .RenderShortcodes | strings.TrimSpace }}
{{ if .Pages }}
{{ range .Pages -}}
- [{{ .Title }}]({{ (.OutputFormats.Get "html").RelPermalink }})
{{ end -}}
{{ end -}}
