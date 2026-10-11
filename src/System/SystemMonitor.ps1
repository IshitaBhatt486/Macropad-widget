Set-StrictMode -Version Latest

if (-not ('MacroPad.NativeMonitor' -as [type])) {
    Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
using System.Threading;

namespace MacroPad {
    public sealed class MonitorSnapshot {
        public readonly int CpuPercent;
        public readonly int RamPercent;
        public readonly long Sequence;
        public MonitorSnapshot(int cpu, int ram, long sequence) { CpuPercent = cpu; RamPercent = ram; Sequence = sequence; }
    }

    public sealed class NativeMonitor : IDisposable {
        [StructLayout(LayoutKind.Sequential)] struct FILETIME { public uint Low; public uint High; }
        [StructLayout(LayoutKind.Sequential, CharSet=CharSet.Auto)] struct MEMORYSTATUSEX {
            public uint Length; public uint MemoryLoad; public ulong TotalPhys; public ulong AvailPhys;
            public ulong TotalPageFile; public ulong AvailPageFile; public ulong TotalVirtual; public ulong AvailVirtual; public ulong AvailExtendedVirtual;
        }
        [DllImport("kernel32.dll")] static extern bool GetSystemTimes(out FILETIME idle, out FILETIME kernel, out FILETIME user);
        [DllImport("kernel32.dll", CharSet=CharSet.Auto)] static extern bool GlobalMemoryStatusEx(ref MEMORYSTATUSEX buffer);
        readonly object sync = new object();
        Timer timer; ulong previousIdle, previousKernel, previousUser; bool hasPrevious; long sequence;
        MonitorSnapshot latest = new MonitorSnapshot(-1, -1, 0);
        public NativeMonitor(int intervalMilliseconds) { timer = new Timer(Sample, null, 0, intervalMilliseconds); }
        static ulong Value(FILETIME value) { return ((ulong)value.High << 32) | value.Low; }
        void Sample(object state) {
            int cpu = -1, ram = -1;
            try {
                FILETIME idle, kernel, user;
                if (GetSystemTimes(out idle, out kernel, out user)) {
                    ulong idleNow = Value(idle), kernelNow = Value(kernel), userNow = Value(user);
                    if (hasPrevious) {
                        ulong total = (kernelNow - previousKernel) + (userNow - previousUser);
                        ulong idleDelta = idleNow - previousIdle;
                        if (total > 0) cpu = (int)Math.Max(0, Math.Min(100, Math.Round(100.0 * (total - idleDelta) / total)));
                    }
                    previousIdle = idleNow; previousKernel = kernelNow; previousUser = userNow; hasPrevious = true;
                }
                MEMORYSTATUSEX memory = new MEMORYSTATUSEX(); memory.Length = (uint)Marshal.SizeOf(typeof(MEMORYSTATUSEX));
                if (GlobalMemoryStatusEx(ref memory)) ram = (int)memory.MemoryLoad;
            } catch { }
            lock (sync) { latest = new MonitorSnapshot(cpu, ram, Interlocked.Increment(ref sequence)); }
        }
        public MonitorSnapshot GetSnapshot() { lock (sync) return latest; }
        public void Dispose() { Timer old = Interlocked.Exchange(ref timer, null); if (old != null) old.Dispose(); }
    }
}
'@
}

function New-MacroPadSystemMonitor { [MacroPad.NativeMonitor]::new(2000) }
function Get-MacroPadSystemStatus { param($Monitor) $Monitor.GetSnapshot() }
function Stop-MacroPadSystemMonitor { param($Monitor) if ($Monitor) { $Monitor.Dispose() } }
