# Run by Ash on his own laptop. Opens ONE pull request on HydroErr from his GitHub account. No paid API use.
$ErrorActionPreference = "Continue"
$up = "BYU-Hydroinformatics/HydroErr"
$title = "Fix treat_values: check replace_inf, not replace_nan, before replacing Inf values"
$branch = "fix-replace-inf"
$me = gh api user --jq .login
if (-not $me) { Write-Host "gh is not logged in. Run: gh auth login"; return }
$open = gh pr list -R $up --state all --author $me --json url --jq ".[].url"
if ($open) { Write-Host "You already have a pull request there: $open"; return }
$work = Join-Path $env:TEMP ("hydroerr-pr-" + (Get-Date -Format "yyyyMMddHHmmss"))
New-Item -ItemType Directory -Force $work | Out-Null
$patch = Join-Path $work "fix.patch"
[IO.File]::WriteAllBytes($patch, [Convert]::FromBase64String("ZGlmZiAtLWdpdCBhL3NyYy9IeWRyb0Vyci91dGlsLnB5IGIvc3JjL0h5ZHJvRXJyL3V0aWwucHkKaW5kZXggN2UzMTNkNi4uNjYyNGQzZSAxMDA2NDQKLS0tIGEvc3JjL0h5ZHJvRXJyL3V0aWwucHkKKysrIGIvc3JjL0h5ZHJvRXJyL3V0aWwucHkKQEAgLTYzLDExICs2MywxMSBAQCBkZWYgdHJlYXRfdmFsdWVzKCAgIyBub3FhOiBDOTAxCiAgICAgICAgICAgICApCiAKICAgICBpZiBucC5hbnkobnAuaXNpbmYob2JzX2NvcHkpKSBvciBucC5hbnkobnAuaXNpbmYoc2ltX2NvcHkpKToKLSAgICAgICAgaWYgcmVwbGFjZV9uYW4gaXMgbm90IE5vbmU6Ci0gICAgICAgICAgICAjIEZpbmRpbmcgdGhlIE5hTnMKKyAgICAgICAgaWYgcmVwbGFjZV9pbmYgaXMgbm90IE5vbmU6CisgICAgICAgICAgICAjIEZpbmRpbmcgdGhlIEluZnMKICAgICAgICAgICAgIHNpbV9pbmYgPSBucC5pc2luZihzaW1fY29weSkKICAgICAgICAgICAgIG9ic19pbmYgPSBucC5pc2luZihvYnNfY29weSkKLSAgICAgICAgICAgICMgUmVwbGFjaW5nIHRoZSBOYU5zIHdpdGggdGhlIGlucHV0CisgICAgICAgICAgICAjIFJlcGxhY2luZyB0aGUgSW5mcyB3aXRoIHRoZSBpbnB1dAogICAgICAgICAgICAgc2ltX2NvcHlbc2ltX2luZl0gPSByZXBsYWNlX2luZgogICAgICAgICAgICAgb2JzX2NvcHlbb2JzX2luZl0gPSByZXBsYWNlX2luZgogCmRpZmYgLS1naXQgYS90ZXN0cy90ZXN0X2hlbHBlcnMucHkgYi90ZXN0cy90ZXN0X2hlbHBlcnMucHkKaW5kZXggZDU5NTEzOS4uMTg0MWI5ZSAxMDA2NDQKLS0tIGEvdGVzdHMvdGVzdF9oZWxwZXJzLnB5CisrKyBiL3Rlc3RzL3Rlc3RfaGVscGVycy5weQpAQCAtMTA1LDYgKzEwNSwyOCBAQCBjbGFzcyBUZXN0SGVscGVyRnVuY3Rpb25zOgogICAgICAgICAgICAgICAgICIgb2JzZXJ2ZWQgZGF0YS4iLAogICAgICAgICAgICAgKQogCisgICAgZGVmIHRlc3RfdHJlYXRfdmFsdWVzX3JlcGxhY2VfaW5mX29ubHkoc2VsZikgLT4gTm9uZToKKyAgICAgICAgc2ltID0gbnAuYXJyYXkoWzIuMCwgbnAuaW5mLCAzLjBdKQorICAgICAgICBvYnMgPSBucC5hcnJheShbMS4wLCAyLjAsIDIuMF0pCisKKyAgICAgICAgd2l0aCB3YXJuaW5ncy5jYXRjaF93YXJuaW5ncygpOgorICAgICAgICAgICAgd2FybmluZ3Muc2ltcGxlZmlsdGVyKCJpZ25vcmUiKQorICAgICAgICAgICAgc2ltX3RyZWF0ZWQsIG9ic190cmVhdGVkID0gaGUudHJlYXRfdmFsdWVzKHNpbSwgb2JzLCByZXBsYWNlX2luZj0wLjApCisKKyAgICAgICAgbnAudGVzdGluZy5hc3NlcnRfZXF1YWwoc2ltX3RyZWF0ZWQsIG5wLmFycmF5KFsyLjAsIDAuMCwgMy4wXSkpCisgICAgICAgIG5wLnRlc3RpbmcuYXNzZXJ0X2VxdWFsKG9ic190cmVhdGVkLCBvYnMpCisKKyAgICBkZWYgdGVzdF90cmVhdF92YWx1ZXNfcmVwbGFjZV9uYW5fb25seV9yZW1vdmVzX2luZihzZWxmKSAtPiBOb25lOgorICAgICAgICBzaW0gPSBucC5hcnJheShbMi4wLCBucC5pbmYsIDMuMF0pCisgICAgICAgIG9icyA9IG5wLmFycmF5KFsxLjAsIDIuMCwgMi4wXSkKKworICAgICAgICB3aXRoIHdhcm5pbmdzLmNhdGNoX3dhcm5pbmdzKCk6CisgICAgICAgICAgICB3YXJuaW5ncy5zaW1wbGVmaWx0ZXIoImlnbm9yZSIpCisgICAgICAgICAgICBzaW1fdHJlYXRlZCwgb2JzX3RyZWF0ZWQgPSBoZS50cmVhdF92YWx1ZXMoc2ltLCBvYnMsIHJlcGxhY2VfbmFuPTAuMCkKKworICAgICAgICBucC50ZXN0aW5nLmFzc2VydF9lcXVhbChzaW1fdHJlYXRlZCwgbnAuYXJyYXkoWzIuMCwgMy4wXSkpCisgICAgICAgIG5wLnRlc3RpbmcuYXNzZXJ0X2VxdWFsKG9ic190cmVhdGVkLCBucC5hcnJheShbMS4wLCAyLjBdKSkKKwogICAgIGRlZiB0ZXN0X3RyZWF0X3ZhbHVlc191bmVxdWFsX2xlbmd0aChzZWxmKSAtPiBOb25lOgogICAgICAgICBzaW0gPSBucC5hcnJheShbMSwgMiwgMywgNF0pCiAgICAgICAgIG9icyA9IG5wLmFycmF5KFsxLCAyLCAzXSkK"))
gh repo fork $up --clone=false
Start-Sleep -Seconds 6
git clone -q -c core.autocrlf=false -b master "https://github.com/$up" (Join-Path $work "HydroErr")
$old = Get-Location
Set-Location (Join-Path $work "HydroErr")
git apply --check $patch
if ($LASTEXITCODE -ne 0) { Write-Host "The patch no longer applies. Nothing was pushed. Tell Claude."; Set-Location $old; return }
git checkout -q -b $branch
git apply $patch
git add -A
$utf8 = New-Object Text.UTF8Encoding $false
$msg = Join-Path $work "msg.txt"
[IO.File]::WriteAllText($msg, "$title`n`nThe Inf branch tested replace_nan, so replace_inf alone dropped the row and`nreplace_nan alone wrote NaN. Adds a test for each case.`n`nCo-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>`n", $utf8)
git commit -q -F $msg
if ($LASTEXITCODE -ne 0) { Write-Host "git commit failed. Nothing was pushed."; Set-Location $old; return }
git push -q -u "https://github.com/$me/HydroErr" $branch
if ($LASTEXITCODE -ne 0) { Write-Host "git push failed. No pull request was opened."; Set-Location $old; return }
$body = @'
The Inf branch of `treat_values` checks `replace_nan` where it should check `replace_inf`:

```python
import HydroErr as he
he.rmse([2, float("inf"), 3], [1.0, 2, 2], replace_inf=0.0)  # 1.0 now (row dropped), 1.414 with this fix
he.rmse([2, float("inf"), 3], [1.0, 2, 2], replace_nan=0.0)  # nan now, 1.0 with this fix (row removed, as when neither is set)
```

The existing test sets both options at once, so it could not see this. I added one test for each
option on its own. Both fail before the change and pass after it.

This is separate from the formula questions in #23. It was found with help from an AI model, which
also helped write the patch.
'@
$bf = Join-Path $work "body.md"
[IO.File]::WriteAllText($bf, $body, $utf8)
gh pr create --repo $up --base master --head "${me}:$branch" --title $title --body-file $bf
Set-Location $old
Write-Host "Done. Paste the pull request link into the thread."
