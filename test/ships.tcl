proc shot {name} { screenshot -raw $::env(OUT)/$name.png }
foreach t {2.8 3.1 3.4 4.0 5.5 7.0 8.5 9.5 10.1 10.4 10.7 11.0 11.5 13.0 15.5} { after time $t "shot s[format %05.1f $t]" }
after time 16 { exit }
