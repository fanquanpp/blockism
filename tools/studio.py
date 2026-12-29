"""Desktop production inspector. Writes through the same validated CLI as automation."""
import json
import subprocess
import sys
import tkinter as tk
from tkinter import ttk, messagebox

import production as prod


class Studio:
    def __init__(self, root):
        self.root = root
        root.title("BLOCKISM    /    纸城制作台")
        root.geometry("1050x710")
        root.minsize(890,620)
        root.configure(bg="#202330")
        root.columnconfigure(1,weight=1)
        root.rowconfigure(1,weight=1)
        style = ttk.Style()
        style.theme_use("clam")
        style.configure(".",font=("Microsoft YaHei UI",11),padding=6)
        style.configure("Treeview",rowheight=34,background="#292d3a",foreground="#fff5df",
                        fieldbackground="#292d3a",borderwidth=0)
        style.map("Treeview",background=[("selected","#a73c32")])
        style.configure("TFrame",background="#f5ecda")
        style.configure("TLabel",background="#f5ecda",foreground="#202330")
        style.configure("TButton",background="#f5ecda",borderwidth=0)
        tk.Label(root,text="◩   纸城制作台     /     BLOCKISM",font=("Microsoft YaHei UI",17,"bold"),
                 bg="#202330",fg="#f5ecda",pady=14).grid(row=0,column=0,columnspan=2,sticky="w",padx=12)
        self.tree = ttk.Treeview(root,show="tree",selectmode="browse")
        self.tree.column("#0",width=285,stretch=False)
        self.tree.grid(row=1,column=0,sticky="ns",padx=(14,20))
        scrollbar = ttk.Scrollbar(root,orient="vertical",command=self.tree.yview)
        scrollbar.grid(row=1,column=0,sticky="nse")
        self.tree.configure(yscrollcommand=scrollbar.set)
        self.tree.bind("<<TreeviewSelect>>",self.select)
        self.form = ttk.Frame(root,padding=18)
        self.form.grid(row=1,column=1,sticky="nsew",padx=(0,14))
        self.form.columnconfigure(1,weight=1)
        self.status = tk.StringVar(value="选择任务、演出或环境。切换条目前请保存修改。")
        tk.Label(root,textvariable=self.status,bg="#202330",fg="#8ee1ce",anchor="w").grid(
            row=2,column=0,columnspan=2,sticky="ew",padx=16,pady=12)
        self.locale = tk.StringVar(value="zh")
        self.job = None
        self.key = None
        root.protocol("WM_DELETE_WINDOW",self.close)
        root.bind("<Control-s>",lambda event:self.save())
        self.reload()

    def confirm_discard(self):
        if not self.key: return True
        for name,(var,_) in self.fields.items():
            if self.initial[name]!=var.get():
                return messagebox.askyesno("尚未保存","放弃当前条目的修改？")
        return True

    def close(self):
        if self.confirm_discard(): self.root.destroy()

    def reload(self):
        if not self.confirm_discard(): return
        self.key = None
        self.catalog,self.env = prod.load()
        self.rooms = prod.read(prod.ROOT/"data/room_index.json")
        self.by_id = {row["page"]+"/"+row["trigger"]:row for row in self.catalog}
        self.stamp = [p.read_bytes() for p in (prod.EVENTS,prod.ENV,prod.SIDE)]
        self.tree.delete(*self.tree.get_children())
        for key,row in self.by_id.items():
            parent = row["page"]+"/quest"
            if not self.tree.exists(parent):
                self.tree.insert("","end",iid=parent,text="◆  "+row["task"]["title"][0])
            self.tree.insert(parent,"end",iid=key,text=row["trigger"]+"   /   "+str(len(row["lines"]))+" 句")
        self.goals = prod.read(prod.SIDE)
        for name,goal in self.goals.items():
            self.tree.insert("","end",iid="goal/"+name,text="◇  "+goal["title"][0])
        self.tree.insert("","end",iid="env",text="◇  环境行为")
        for name in self.env:
            self.tree.insert("env","end",iid="env/"+name,text=name)
        self.tree.selection_set(self.tree.get_children()[0])

    def field(self,key,label,value,values=()):
        i = len(self.fields)+1
        ttk.Label(self.form,text=label).grid(row=i,column=0,sticky="w")
        var = tk.StringVar(value=str(value))
        self.fields[key] = (var,type(value))
        widget = (ttk.Combobox(self.form,textvariable=var,values=values,state="readonly") if values
                  else ttk.Entry(self.form,textvariable=var))
        widget.grid(row=i,column=1,sticky="ew",pady=3)

    def select(self,event=None):
        if not self.tree.selection(): return
        key = self.tree.selection()[0]
        if key==self.key: return
        if not self.confirm_discard():
            self.tree.selection_set(self.key)
            return
        if key=="env":
            self.tree.item(key,open=True)
            self.tree.selection_set(self.tree.get_children(key)[0])
            return
        for widget in self.form.winfo_children(): widget.destroy()
        self.key = key
        self.fields = {}
        page,kind = key.split("/")
        ttk.Label(self.form,text=key,font=("Consolas",15,"bold")).grid(row=0,column=0,columnspan=2,sticky="w")
        if page=="goal":
            goal = self.goals[kind]
            for i,lang in enumerate(("中文","English","日本語")):
                self.field(str(i),lang,goal["title"][i])
            self.field("source","计数类型",goal["source"],["marks","folds","pages"])
            self.field("goal","目标数量",goal["goal"])
            self.field("plate","插画",goal["plate"],prod.PLATES[1:])
        elif page=="env":
            for k,v in self.env[kind].items():
                lo,hi = prod.LIMITS[kind][k]
                self.field(k,f"{k}    [{lo}, {hi}]",float(v))
            rooms = [r["id"] for r in self.rooms.values() if kind in r["kinds"]]
            if rooms:
                selected = tk.StringVar(value=rooms[0])
                ttk.Combobox(self.form,textvariable=selected,values=rooms,state="readonly",width=13).grid(row=7,column=0)
                ttk.Button(self.form,text=f"调试环境   /   {len(rooms)} 个街区",
                           command=lambda:self.launch(["gm","--street",selected.get(),"--device",kind])).grid(row=7,column=1,sticky="w")
        elif kind=="quest":
            task = self.by_id[page+"/enter"]["task"]
            for i,lang in enumerate(("中文","English","日本語")):
                self.field(str(i),lang,task["title"][i])
                if "optional" in task:
                    self.field("seat"+str(i),"◇  "+lang,task["optional"]["seat"][i])
            ttk.Label(self.form,text="进度   "+"  →  ".join(task["steps"])).grid(row=8,column=0,columnspan=2,sticky="w")
        else:
            cue = self.by_id[key]
            self.field("end","末句序号",cue["end"])
            self.field("plate","插画",cue["plate"],prod.PLATES)
            self.field("motion","入场",cue["motion"],["still","lift","unfold"])
            self.field("pace","阅读时长倍率",float(cue["pace"]))
            self.lines = tk.Listbox(self.form,height=6,font=("Microsoft YaHei UI",11),exportselection=False)
            self.lines.grid(row=6,column=0,columnspan=2,sticky="ew",pady=10)
            for i,line in enumerate(cue["lines"],cue["start"]+1):
                self.lines.insert("end",f"{i:02d}   {line}")
            if cue["lines"]:
                self.lines.selection_set(0)
                ttk.Combobox(self.form,textvariable=self.locale,values=["zh","en","ja"],state="readonly",width=6).grid(row=7,column=0)
                ttk.Button(self.form,text="排练已保存的台词",command=self.play).grid(row=7,column=1,sticky="w")
            else:
                ttk.Label(self.form,text="此节点没有新增台词").grid(row=7,column=0,columnspan=2,sticky="w")
        self.initial = {k:v.get() for k,(v,_) in self.fields.items()}
        actions = ttk.Frame(self.form)
        actions.grid(row=10,column=0,columnspan=2,sticky="sw",pady=14)
        ttk.Button(actions,text="校验并保存",command=self.save).pack(side="left")
        ttk.Button(actions,text="重新读取",command=self.reload).pack(side="left",padx=10)
        if page.startswith("ch"):
            ttk.Button(actions,text="三语分镜",command=lambda:self.launch(["storyboard","--page",page])).pack(side="left",padx=4)
        ttk.Button(actions,text="运行制作回归",command=lambda:self.launch(["production"])).pack(side="left")

    def changes(self):
        data = {key:cast(var.get()) for key,(var,cast) in self.fields.items()}
        if self.key.startswith("goal/"):
            data["title"] = [data.pop(str(i)) for i in range(3)]
            return data
        if not self.key.endswith("/quest"): return data
        patch = {"title":[data[str(i)] for i in range(3)]}
        if "seat0" in data: patch["optional"] = {"seat":[data["seat"+str(i)] for i in range(3)]}
        return patch

    def save(self):
        if self.job is not None: return
        if self.stamp!=[p.read_bytes() for p in (prod.EVENTS,prod.ENV,prod.SIDE)]:
            messagebox.showerror("文件已更新","请重新读取后再编辑。")
            return
        try:
            prod.edit(self.key,self.changes())
        except (ValueError,OSError) as error:
            messagebox.showerror("校验失败",str(error))
            return
        old = self.key
        self.key = None
        self.reload()
        self.tree.selection_set(old)
        self.tree.see(old)
        self.launch(["sync"])

    def play(self):
        if not self.lines.curselection(): return
        line = self.by_id[self.key]["start"]+1+self.lines.curselection()[0]
        self.launch(["rehearse",self.key.split("/")[0],"--line",str(line),"--language",self.locale.get()])

    def launch(self,args):
        if self.job is not None: return
        self.job = subprocess.Popen([sys.executable,"tools/blockism.py",*args],cwd=prod.ROOT)
        self.pid = self.job.pid
        self.action = args[0]
        self.status.set("运行中    /    "+" ".join(args))
        self.poll()

    def poll(self):
        result = self.job.poll()
        if result is None:
            self.root.after(300,self.poll)
            return
        self.job = None
        self.status.set("完成" if result==0 else "运行失败，请查看终端与 build/workbench 日志。")
        if self.action=="storyboard" and result==0:
            import webbrowser
            pages = sorted((prod.ROOT/"build/workbench").glob(f"*-{self.pid}/index.html"))
            if pages: webbrowser.open(pages[-1].as_uri())


def main():
    root = tk.Tk()
    Studio(root)
    root.mainloop()
