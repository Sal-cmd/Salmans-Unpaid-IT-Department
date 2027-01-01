// Compiled locally by Windows PowerShell. The CSV is treated strictly as data.
using System;
using System.IO;
using System.Text;
using System.Diagnostics;
using System.Collections.Generic;
using System.Globalization;
using System.Runtime.InteropServices;
namespace Mint12 {
    public sealed class Result {
        public string App, Metric;
        public int Count, Spikes, Skipped, Streams, PeakSecond, Process;
        public double Average, Low, Worst, Seconds, FirstQpc;
        // Nearest-rank 99th percentile. Preserve sorted intervals for arbitrary FPS targets.
        public double P99Ms;
        internal double[] Sorted;
        public int OverTwice(int target) {
            if (target < 1 || target > 1000) throw new ArgumentOutOfRangeException("target");
            int lo=0, hi=Sorted.Length;
            double threshold=2000.0 / target;
            while (lo < hi) {
                int mid=lo+(hi-lo)/2;
                if (Sorted[mid] <= threshold) lo=mid+1; else hi=mid;
            }
            return Sorted.Length-lo;
        }
        public double[] Peaks;
        public double[] Busy;
    }
    public static class Frames {
        private sealed class Track {
            public string App;
            public int Pid;
            public List<double> Ms = new List<double>();
            public List<double> Times = new List<double>();
            public List<double> Gpu = new List<double>();
        }
        static string[] Split(string text) {
            if (text.IndexOf('"') < 0) return text.Split(',');
            List<string> parts = new List<string>();
            StringBuilder field = new StringBuilder();
            bool quote=false;
            for(int i=0; i<text.Length; ++i) {
                char ch=text[i];
                if(ch=='"') {
                    if (quote && i+1<text.Length && text[i+1]=='"') { field.Append('"'); ++i; }
                    else quote=!quote;
                } else if (ch==',' && !quote) { parts.Add(field.ToString());field.Clear(); }
                else field.Append(ch);
            }
            if (quote) return new string[0];
            parts.Add(field.ToString());
            return parts.ToArray();
        }
        static int Col(string[] h,string key) {
            for(int i=0;i<h.Length;i++) if(String.Equals(h[i].Trim(),key,StringComparison.OrdinalIgnoreCase)) return i;
            return -1;
        }
        static double Parse(string s) {
            double n;
            if (!Double.TryParse(s,NumberStyles.Float,CultureInfo.InvariantCulture,out n) || Double.IsNaN(n) || Double.IsInfinity(n)) return -1;
            return n;
        }
        public static Result Read(string path,int target) {
            Dictionary<string,Track> tracks = new Dictionary<string,Track>();
            Track best=null;
            int lost=0, rows=0, matched=0;
            string metric;
            using(FileStream fs=new FileStream(path,FileMode.Open,FileAccess.Read,FileShare.Read)) {
                if (fs.Length>67108864) throw new InvalidDataException("LargeCSV");
                using(StreamReader sr=new StreamReader(fs,Encoding.UTF8,true)) {
                    string[] h=Split(sr.ReadLine()??"");
                    int ms=Col(h,"FrameTime"), app=Col(h,"Application"), pid=Col(h,"ProcessID"), chain=Col(h,"SwapChainAddress");
                    int q=Col(h,"CPUStartQPC"),gpu=Col(h,"GPUBusy");
                    if (ms<0) ms=Col(h,"MsBetweenPresents");
                    if (ms<0 || (target>0 && pid<0)) throw new InvalidDataException("Header");
                    if (q<0) q=Col(h,"TimeInQPC");
                    if (q<0) q=Col(h,"QPCTime");
                    metric=h[ms].Trim();
                    string line;
                    while((line=sr.ReadLine())!=null) {
                        if(++rows>250000 || line.Length>16384) throw new InvalidDataException("LargeCSV");
                        string[] f=Split(line);
                        if(f.Length!=h.Length) {lost++;continue;}
                        int process=0;
                        if(pid>=0 && !Int32.TryParse(f[pid],out process)) {lost++;continue;}
                        if(target>0 && target!=process) continue;
                        ++matched;
                        double delta=Parse(f[ms]);
                        if(delta<=0 || delta>60000) {lost++; continue;}
                        string name=app<0?"CSV":f[app].Trim();
                        if(name.Length>140 || name.IndexOf('\0')>=0) {lost++;continue;}
                        string key=process.ToString()+"|"+name+"|"+(chain<0?"":f[chain]);
                        Track t;
                        if(!tracks.TryGetValue(key,out t)) {
                            if(tracks.Count>=1000) throw new InvalidDataException("LargeCSV");
                            t=new Track();t.App=name;t.Pid=process;tracks.Add(key,t);
                        }
                        t.Ms.Add(delta);
                        t.Times.Add(q>=0?Parse(f[q]):-1);
                        t.Gpu.Add(gpu>=0?Parse(f[gpu]):-1);
                        if(best==null || best.Ms.Count<t.Ms.Count) best=t;
                    }
                }
            }
            if(target>0 && rows>0 && matched==0) throw new InvalidDataException("NoMatch");
            if(best==null) throw new InvalidDataException("NoFrames");
            if(best.Ms.Count<30) throw new InvalidDataException("TooFewFrames");
            return Calculate(best,lost,tracks.Count,metric);
        }
        public static Result Demo(bool second) {
            Track t=new Track();t.App="Game demo";
            double time=0;
            while(time<60000) {
                int i=t.Ms.Count;
                double delta=(second?6.6:6.5)+Math.Sin(i*.37)*1.2;
                if(i%(second?2451:725)==392) delta=second?31:51;
                t.Ms.Add(delta);t.Gpu.Add(delta*0.76);t.Times.Add(-1);time+=delta;
            }
            return Calculate(t,0,1,"FrameTime");
        }
        static Result Calculate(Track t,int skipped,int streams,string metric) {
            Result r=new Result();
            r.App=t.App;r.Process=t.Pid;r.Skipped=skipped;r.Streams=streams;r.Metric=metric;
            r.Count=t.Ms.Count;
            double total=0;
            foreach(double m in t.Ms) total+=m;
            r.Seconds=total/1000.0;
            if(r.Seconds>600) throw new InvalidDataException("LargeCSV");
            if(r.Seconds<0.2) throw new InvalidDataException("NoFrames");
            r.Average=1000.0*r.Count/total;
            double[] sorted=t.Ms.ToArray();
            Array.Sort(sorted);
            r.Sorted=sorted;
            r.P99Ms=sorted[(r.Count*99+99)/100-1];
            int tail=(int)Math.Ceiling(r.Count*0.01);
            double slow=0;
            for(int i=1;i<=tail;i++) slow+=sorted[r.Count-i];
            r.Low=1000.0*tail/slow;
            r.FirstQpc=t.Times[0]>0?t.Times[0]:0;
            double elapsed=0;
            int bins=Math.Max(1,(int)Math.Floor((total-t.Ms[r.Count-1])/1000.0)+1);
            r.Peaks=new double[bins];r.Busy=new double[bins];
            for(int i=0;i<bins;i++) r.Busy[i]=-1;
            for(int i=0;i<r.Count;i++) {
                int bin=Math.Min(bins-1,(int)(elapsed/1000.0));
                double d=t.Ms[i];
                r.Peaks[bin]=Math.Max(r.Peaks[bin],d);
                r.Busy[bin]=Math.Max(r.Busy[bin],t.Gpu[i]);
                if(d>25) r.Spikes++;
                if(d>r.Worst) {r.Worst=d;r.PeakSecond=bin;}
                elapsed+=d;
            }
            return r;
        }
    }

    // Query the selected Windows display, including secondary displays. No mode is changed.
    public static class ScreenRate {
        [StructLayout(LayoutKind.Explicit, CharSet=CharSet.Unicode, Size=220)]
        private struct Mode {
            [FieldOffset(68)] public ushort Size;
            [FieldOffset(184)] public uint Frequency;
        }
        [DllImport("user32.dll", CharSet=CharSet.Unicode, EntryPoint="EnumDisplaySettingsW",ExactSpelling=true)]
        private static extern bool Read(string name,int mode,ref Mode data);
        public static int Get(string name) {
            Mode data=new Mode();data.Size=220;
            if(!Read(name,-1,ref data) || data.Frequency<2 || data.Frequency>2000) return 0;
            return (int)data.Frequency;
        }
    }
}
