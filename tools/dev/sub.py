def sub(path, pairs):
    s=open(path,encoding="utf-8",newline="").read()
    crlf="\r\n" in s
    s=s.replace("\r\n","\n")
    for p in pairs:
        a,b=p[0],p[1]; want=p[2] if len(p)>2 else 1
        n=s.count(a)
        assert n==want, (path, n, a[:90])
        s=s.replace(a,b)
    open(path,"w",encoding="utf-8",newline="").write(s.replace("\n","\r\n") if crlf else s)
