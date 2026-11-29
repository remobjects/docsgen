namespace DocsGen.Editor
{
    public delegate void GitStatusChanged();

    public class ProjectGitStatus
    {
        private Dictionary<string,string> statuses = new Dictionary<string,string>();
        private string snapshot = "";
        private bool scanning;
        private double nextScan;

        public string? suffixForPath(string! path)
        {
            return statuses[path];
        }

        public void refresh(string! root, string! output, GitStatusChanged changed)
        {
            var now = NSDate.timeIntervalSinceReferenceDate;
            if (scanning || now < nextScan)
                return;
            scanning = true;
            nextScan = now + 3;
            SBLDispatch.dispatchAsyncOnSourceControlThread(() => {
                string repository = root;
                string result = "";
                try
                {
                    while (repository != null && !Path.Combine(repository,".git").FileOrFolderExists)
                    {
                        var parent = repository.ParentDirectory;
                        if (parent == repository)
                            break;
                        repository = parent;
                    }
                    if (repository != null && Path.Combine(repository,".git").FileOrFolderExists)
                    {
                        var args = new List<string> { "--no-optional-locks", "status", "--porcelain=v1", "-z", "--untracked-files=all", "--", "." };
                        if (length(output) > 0)
                            args.Add(":(exclude,literal)" + output);
                        string stdout;
                        if (Process.Run("/usr/bin/git",args,null,root,out stdout) == 0)
                            result = stdout ?? "";
                    }
                }
                catch (Exception)
                {
                    // A project remains browsable when Git is unavailable.
                }
                var updated = result != snapshot;
                var values = updated ? parse(repository,result) : null;
                SBLDispatch.dispatchAsyncOnUIThread(() => {
                    scanning = false;
                    if (updated)
                    {
                        snapshot = result;
                        statuses = values;
                        changed();
                    }
                });
            });
        }

        private static Dictionary<string,string> parse(string repository, string output)
        {
            var values = new Dictionary<string,string>();
            var records = output.Split('\0');
            for (int i = 0; i < records.Count; i++)
            {
                var entry = records[i];
                if (length(entry) < 4)
                    continue;
                string state = entry.Substring(0,2);
                string path = Path.Combine(repository,entry.Substring(3));
                if (state.Contains("R") || state.Contains("C"))
                    i++; // In -z output the destination precedes the old filename.
                if (state == "??")
                    values[path] = "{new}";
                else if (state.Contains("U") || state == "AA" || state == "DD")
                    values[path] = "{conflict}";
                else
                    values[path] = "{" + (state[0] == state[1] ? state.Substring(0,1) : state.Trim()) + "}";
            }
            return values;
        }
    }
}
