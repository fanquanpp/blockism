"""Exercise the actual desktop form without changing working content."""
from pathlib import Path
from contextlib import ExitStack
import sys
import tempfile
from unittest.mock import patch

sys.path.insert(0,str(Path(__file__).resolve().parents[1]/"tools"))
import studio
import production as prod


def run():
    with ExitStack() as stack:
        tmp = Path(stack.enter_context(tempfile.TemporaryDirectory()))
        for key in ("EVENTS","ENV","SIDE"):
            path = tmp/getattr(prod,key).name
            path.write_bytes(getattr(prod,key).read_bytes())
            stack.enter_context(patch.object(prod,key,path))
        root = studio.tk.Tk()
        root.withdraw()
        stack.callback(root.destroy)
        errors = []
        root.report_callback_exception = lambda *args: errors.append(args)
        app = studio.Studio(root)
        jobs = []
        app.launch = jobs.append
        root.update()

        def select(key):
            app.tree.selection_set(key)
            root.update()
            assert app.key==key,(key,app.key,errors)

        count = 0
        for parent in app.tree.get_children():
            for key in (parent,*app.tree.get_children(parent)):
                if key=="env": continue
                select(key)
                prod.edit(key,app.changes())
                count += 1
        app.reload()
        root.update()
        cue = next(c for c in app.catalog if c["lines"])
        select(cue["page"]+"/"+cue["trigger"])
        app.play()
        assert jobs.pop()==["rehearse",cue["page"],"--line",str(cue["start"]+1),"--language","zh"]
        app.fields["pace"][0].set("1.24")
        with patch.object(studio.messagebox,"askyesno",return_value=False):
            app.tree.selection_set("env/eye")
            root.update()
            assert app.key==cue["page"]+"/"+cue["trigger"]
        with patch.object(studio.messagebox,"showerror") as alert:
            app.save()
            root.update()
            assert not alert.called and jobs.pop()==["sync"]
            assert prod.read(prod.EVENTS)[cue["page"]]["cues"][cue["trigger"]]["pace"]==1.24
            select("env/eye")
            app.fields["lock"][0].set("-2")
            app.save()
            assert alert.called and prod.read(prod.ENV)["eye"]["lock"]>0
        assert not errors,errors
        print("STUDIO forms",count,"errors=0")


if __name__=="__main__":
    run()
