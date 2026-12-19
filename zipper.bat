"c:\Program Files\7-Zip\7z.exe" a "diisis.zip" "addons\diisis" -x!loner-dog-template,vn-template
"c:\Program Files\7-Zip\7z.exe" a "loner-dog-template.zip" "addons\loner-dog-template" -x!diisis,vn-template
"c:\Program Files\7-Zip\7z.exe" a "vn-template.zip" "addons\vn-template" -x!diisis,loner-dog-template
pause