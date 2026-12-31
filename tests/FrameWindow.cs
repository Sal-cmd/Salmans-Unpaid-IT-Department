// Minimal software-rendered DXGI window for Windows hosted tests with no physical GPU.
// D3D11 WARP supplies a swap chain with real Present events; no game or game hook is used.
using System;
using System.Runtime.InteropServices;

public sealed class FrameWindow : IDisposable {
    [StructLayout(LayoutKind.Sequential)]
    struct Desc {
        public uint Width, Height, RateNumerator, RateDenominator, Format, Scanline, Scaling;
        public uint Samples, Quality, Usage, BufferCount;
        public IntPtr Window;
        public uint Windowed, Effect, Flags;
    }
    [ComImport, Guid("310D36A0-D2E7-4C0A-AA04-6A9D23B8886A"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    interface SwapChain {
        void SetPrivateData(); void SetPrivateDataInterface(); void GetPrivateData(); void GetParent();
        void GetDevice();
        [PreserveSig] int Present(uint interval, uint flags);
    }
    [DllImport("d3d11.dll", ExactSpelling=true)]
    static extern int D3D11CreateDeviceAndSwapChain(IntPtr adapter, uint driver, IntPtr software, uint flags,
        IntPtr levels, uint count, uint sdk, ref Desc desc, out SwapChain swap, out IntPtr device,
        IntPtr chosen, out IntPtr context);
    SwapChain swap;
    IntPtr device, context;
    public FrameWindow(IntPtr hwnd) {
        Desc d = new Desc {Width=480,Height=270,RateNumerator=60,RateDenominator=1,Format=28,
                           Samples=1, Usage=32, BufferCount=2, Window=hwnd, Windowed=1};
        Marshal.ThrowExceptionForHR(D3D11CreateDeviceAndSwapChain(IntPtr.Zero,5,IntPtr.Zero,0,
           IntPtr.Zero,0,7,ref d,out swap,out device,IntPtr.Zero,out context));
    }
    public int Draw() {return swap.Present(0,0);}
    public void Dispose() {
        if (swap!=null) Marshal.ReleaseComObject(swap);
        if (context!=IntPtr.Zero) Marshal.Release(context);
        if (device!=IntPtr.Zero) Marshal.Release(device);
    }
}
