param(
  [ValidateSet("app", "emulator")]
  [string]$Service = "app"
)

if ($Service -eq "emulator") {
  docker logs -f aws-emulator
} else {
  docker logs -f aws-emulator-sample-app
}
