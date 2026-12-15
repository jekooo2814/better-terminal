using System.Runtime.InteropServices;
public static class WiredStats {
 [DllImport("kernel32.dll")] public static extern ulong GetTickCount64();
 [DllImport("kernel32.dll")] static extern bool GetSystemTimes(out long idle,out long kernel,out long user);
 public static long[] Sample(){ long i,k,u; GetSystemTimes(out i,out k,out u); return new long[]{i,k+u}; }
}
