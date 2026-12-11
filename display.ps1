#Requires -Version 5.1
[CmdletBinding()]
param(
    [Parameter(Position = 0)]
    [string]$Command,

    [Parameter(Position = 1, ValueFromRemainingArguments = $true)]
    [string[]]$Arguments
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

if (-not ('DisplayNative' -as [type])) {
Add-Type -TypeDefinition @'
using System;
using System.Collections.Generic;
using System.Runtime.InteropServices;
using System.Text;
using System.Threading;

public static class DisplayNative
{
    [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)]
    public struct DEVMODE
    {
        [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 32)] public string dmDeviceName;
        public short dmSpecVersion;
        public short dmDriverVersion;
        public short dmSize;
        public short dmDriverExtra;
        public int dmFields;
        public int dmPositionX;
        public int dmPositionY;
        public int dmDisplayOrientation;
        public int dmDisplayFixedOutput;
        public short dmColor;
        public short dmDuplex;
        public short dmYResolution;
        public short dmTTOption;
        public short dmCollate;
        [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 32)] public string dmFormName;
        public short dmLogPixels;
        public int dmBitsPerPel;
        public int dmPelsWidth;
        public int dmPelsHeight;
        public int dmDisplayFlags;
        public int dmDisplayFrequency;
        public int dmICMMethod;
        public int dmICMIntent;
        public int dmMediaType;
        public int dmDitherType;
        public int dmReserved1;
        public int dmReserved2;
        public int dmPanningWidth;
        public int dmPanningHeight;
    }

    [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)]
    public struct DISPLAY_DEVICE
    {
        public int cb;
        [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 32)] public string DeviceName;
        [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 128)] public string DeviceString;
        public int StateFlags;
        [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 128)] public string DeviceID;
        [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 128)] public string DeviceKey;
    }

    [StructLayout(LayoutKind.Sequential, Pack = 8)]
    public struct NV_VIEWPORTF { public float x, y, w, h; }

    [StructLayout(LayoutKind.Sequential, Pack = 8)]
    public struct NV_TIMINGEXT
    {
        public uint flag;
        public ushort rr;
        public uint rrx1k;
        public uint aspect;
        public ushort rep;
        public uint status;
        [MarshalAs(UnmanagedType.ByValArray, SizeConst = 40)] public byte[] name;
    }

    [StructLayout(LayoutKind.Sequential, Pack = 8)]
    public struct NV_TIMING
    {
        public ushort HVisible, HBorder, HFrontPorch, HSyncWidth, HTotal;
        public byte HSyncPol;
        public ushort VVisible, VBorder, VFrontPorch, VSyncWidth, VTotal;
        public byte VSyncPol;
        public ushort interlaced;
        public uint pclk;
        public NV_TIMINGEXT etc;
    }

    [StructLayout(LayoutKind.Sequential, Pack = 8)]
    public struct NV_CUSTOM_DISPLAY
    {
        public uint version;
        public uint width;
        public uint height;
        public uint depth;
        public int colorFormat;
        public NV_VIEWPORTF srcPartition;
        public float xRatio;
        public float yRatio;
        public NV_TIMING timing;
        public uint hwModeSetOnly;
    }

    [StructLayout(LayoutKind.Explicit, Pack = 8, Size = 12)]
    public struct NV_TIMING_FLAG
    {
        [FieldOffset(0)] public ushort flags;
        [FieldOffset(4)] public byte formatId;
        [FieldOffset(8)] public byte scaling;
    }

    [StructLayout(LayoutKind.Sequential, Pack = 8)]
    public struct NV_TIMING_INPUT
    {
        public uint version;
        public uint width;
        public uint height;
        public float rr;
        public NV_TIMING_FLAG flag;
        public int type;
    }

    [StructLayout(LayoutKind.Sequential, Pack = 8)]
    public struct NV_DISPLAYCONFIG_PATH_ADVANCED_TARGET_INFO_V1
    {
        public uint version;
        public int rotation;
        public int scaling;
        public uint refreshRate1K;
        public uint flags;
        public int connector;
        public uint tvFormat;
        public int timingOverride;
        public NV_TIMING timing;
    }

    [StructLayout(LayoutKind.Sequential, Pack = 8)]
    public struct NV_DISPLAYCONFIG_PATH_TARGET_INFO_V2
    {
        public uint displayId;
        public IntPtr details;
        public uint targetId;
    }

    [StructLayout(LayoutKind.Sequential, Pack = 8)]
    public struct NV_DISPLAYCONFIG_SOURCE_MODE_INFO_V1
    {
        public uint width, height, colorDepth, colorFormat;
        public int posX, posY;
        public uint spanningOrientation, flags;
    }

    [StructLayout(LayoutKind.Sequential, Pack = 8)]
    public struct NV_DISPLAYCONFIG_PATH_INFO_V2
    {
        public uint version;
        public uint sourceId;
        public uint targetInfoCount;
        public IntPtr targetInfo;
        public IntPtr sourceModeInfo;
        public uint flags;
        public IntPtr osAdapterID;
    }

    [DllImport("user32.dll", CharSet = CharSet.Unicode)]
    static extern bool EnumDisplaySettingsEx(string lpszDeviceName, int iModeNum, ref DEVMODE lpDevMode, int dwFlags);

    [DllImport("user32.dll", CharSet = CharSet.Unicode)]
    static extern int ChangeDisplaySettingsEx(string lpszDeviceName, ref DEVMODE lpDevMode, IntPtr hwnd, int dwflags, IntPtr lParam);

    [DllImport("user32.dll", CharSet = CharSet.Unicode)]
    static extern bool EnumDisplayDevices(string lpDevice, uint iDevNum, ref DISPLAY_DEVICE lpDisplayDevice, uint dwFlags);

    [DllImport("nvapi64.dll", EntryPoint = "nvapi_QueryInterface", CallingConvention = CallingConvention.Cdecl)]
    static extern IntPtr QueryInterface(uint id);

    [UnmanagedFunctionPointer(CallingConvention.Cdecl)] delegate int InitDel();
    [UnmanagedFunctionPointer(CallingConvention.Cdecl)] delegate int IdByNameDel([MarshalAs(UnmanagedType.LPStr)] string name, out uint id);
    [UnmanagedFunctionPointer(CallingConvention.Cdecl)] delegate int GetTimingDel(uint id, ref NV_TIMING_INPUT input, out NV_TIMING timing);
    [UnmanagedFunctionPointer(CallingConvention.Cdecl)] delegate int EnumCustomDel(uint id, uint index, ref NV_CUSTOM_DISPLAY display);
    [UnmanagedFunctionPointer(CallingConvention.Cdecl)] delegate int TryCustomDel(uint[] ids, uint count, ref NV_CUSTOM_DISPLAY display);
    [UnmanagedFunctionPointer(CallingConvention.Cdecl)] delegate int SaveCustomDel(uint[] ids, uint count, uint outputOnly, uint monitorOnly);
    [UnmanagedFunctionPointer(CallingConvention.Cdecl)] delegate int RevertCustomDel(uint[] ids, uint count);
    [UnmanagedFunctionPointer(CallingConvention.Cdecl)] delegate int GetConfigDel(ref uint count, IntPtr paths);
    [UnmanagedFunctionPointer(CallingConvention.Cdecl)] delegate int SetConfigDel(uint count, IntPtr paths, uint flags);

    const int CDS_TEST = 0x2;
    const int DM_BITSPERPEL = 0x00040000;
    const int DM_PELSWIDTH = 0x00080000;
    const int DM_PELSHEIGHT = 0x00100000;
    const int DM_DISPLAYFREQUENCY = 0x00400000;
    const uint NV_CUSTOM_DISPLAY_VER = (1u << 16) | 144u;
    const uint NV_PATH_INFO_VER = (2u << 16) | 48u;
    const uint NV_DETAILS_VER = (1u << 16) | 128u;
    const uint NV_SAVE_TO_PERSISTENCE = 0x2u;
    const uint NV_NON_NVIDIA = 0x1u;
    const int NVAPI_END_ENUMERATION = -7;
    const int NVAPI_DEVICE_BUSY = -108;

    public class DisplayModeInfo
    {
        public int Width;
        public int Height;
        public int Refresh;
        public int BitsPerPel;
        public string Adapter;
    }

    public class CustomDisplayInfo
    {
        public uint Index;
        public int SourceWidth;
        public int SourceHeight;
        public int TimingWidth;
        public int TimingHeight;
        public int Refresh;
        public uint PixelClock;
    }

    public class CustomDisplayResult
    {
        public int Status;
        public CustomDisplayInfo[] Displays;
    }

    static T Get<T>(uint id)
    {
        IntPtr p = QueryInterface(id);
        if (p == IntPtr.Zero) throw new InvalidOperationException("NVAPI QueryInterface falhou para 0x" + id.ToString("X8"));
        return Marshal.GetDelegateForFunctionPointer<T>(p);
    }

    public static string GetPrimaryAdapter()
    {
        for (uint i = 0; i < 16; i++)
        {
            DISPLAY_DEVICE dd = new DISPLAY_DEVICE();
            dd.cb = Marshal.SizeOf(typeof(DISPLAY_DEVICE));
            if (!EnumDisplayDevices(null, i, ref dd, 0)) break;
            if ((dd.StateFlags & 4) != 0) return dd.DeviceName;
        }
        return null;
    }

    public static DisplayModeInfo GetCurrentMode()
    {
        string adapter = GetPrimaryAdapter();
        if (adapter == null) return null;
        DEVMODE dm = new DEVMODE();
        dm.dmSize = (short)Marshal.SizeOf(typeof(DEVMODE));
        if (!EnumDisplaySettingsEx(adapter, -1, ref dm, 0)) return null;
        return new DisplayModeInfo
        {
            Width = dm.dmPelsWidth,
            Height = dm.dmPelsHeight,
            Refresh = dm.dmDisplayFrequency,
            BitsPerPel = dm.dmBitsPerPel,
            Adapter = adapter
        };
    }

    public static int SetStandardMode(int width, int height, int refresh)
    {
        string adapter = GetPrimaryAdapter();
        if (adapter == null) return -100;
        DEVMODE original = new DEVMODE();
        original.dmSize = (short)Marshal.SizeOf(typeof(DEVMODE));
        if (!EnumDisplaySettingsEx(adapter, -1, ref original, 0)) return -100;

        DEVMODE desired = original;
        desired.dmPelsWidth = width;
        desired.dmPelsHeight = height;
        desired.dmDisplayFrequency = refresh;
        desired.dmBitsPerPel = original.dmBitsPerPel;
        desired.dmFields = DM_PELSWIDTH | DM_PELSHEIGHT | DM_DISPLAYFREQUENCY | DM_BITSPERPEL;

        int test = ChangeDisplaySettingsEx(adapter, ref desired, IntPtr.Zero, CDS_TEST, IntPtr.Zero);
        if (test != 0) return test;

        int apply = ChangeDisplaySettingsEx(adapter, ref desired, IntPtr.Zero, 0, IntPtr.Zero);
        if (apply != 0) return apply;

        Thread.Sleep(300);
        DEVMODE now = new DEVMODE();
        now.dmSize = (short)Marshal.SizeOf(typeof(DEVMODE));
        if (!EnumDisplaySettingsEx(adapter, -1, ref now, 0)) return -100;
        if (now.dmPelsWidth != width || now.dmPelsHeight != height || Math.Abs(now.dmDisplayFrequency - refresh) > 1)
        {
            ChangeDisplaySettingsEx(adapter, ref original, IntPtr.Zero, 0, IntPtr.Zero);
            return -999;
        }
        return 0;
    }

    public static uint GetDisplayId()
    {
        string adapter = GetPrimaryAdapter();
        if (adapter == null) throw new InvalidOperationException("Monitor principal nao encontrado.");
        IdByNameDel del = Get<IdByNameDel>(0xae457190);
        uint id;
        int status = del(adapter, out id);
        if (status != 0) throw new InvalidOperationException("NVAPI nao encontrou o display (codigo " + status + ").");
        return id;
    }

    static NV_CUSTOM_DISPLAY NewCustomDisplay()
    {
        NV_CUSTOM_DISPLAY cd = new NV_CUSTOM_DISPLAY();
        cd.version = NV_CUSTOM_DISPLAY_VER;
        cd.timing.etc.name = new byte[40];
        return cd;
    }

    public static CustomDisplayResult EnumCustomDisplays()
    {
        CustomDisplayResult result = new CustomDisplayResult();
        result.Displays = new CustomDisplayInfo[0];
        try
        {
            uint displayId = GetDisplayId();
            EnumCustomDel enumDel = Get<EnumCustomDel>(0xa2072d59);
            List<CustomDisplayInfo> list = new List<CustomDisplayInfo>();
            for (uint i = 0; i < 64; i++)
            {
                NV_CUSTOM_DISPLAY cd = NewCustomDisplay();
                int status = enumDel(displayId, i, ref cd);
                if (status == NVAPI_END_ENUMERATION) break;
                if (status != 0) { result.Status = status; result.Displays = list.ToArray(); return result; }
                int refresh = cd.timing.etc.rr;
                if (refresh == 0 && cd.timing.HTotal > 0 && cd.timing.VTotal > 0)
                    refresh = (int)Math.Round(cd.timing.pclk * 10000.0 / (cd.timing.HTotal * cd.timing.VTotal));
                list.Add(new CustomDisplayInfo
                {
                    Index = i,
                    SourceWidth = (int)cd.width,
                    SourceHeight = (int)cd.height,
                    TimingWidth = cd.timing.HVisible,
                    TimingHeight = cd.timing.VVisible,
                    Refresh = refresh,
                    PixelClock = cd.timing.pclk
                });
            }
            result.Status = 0;
            result.Displays = list.ToArray();
            return result;
        }
        catch (Exception ex)
        {
            result.Status = -1000;
            result.Displays = new CustomDisplayInfo[0];
            Console.Error.WriteLine(ex.Message);
            return result;
        }
    }

    public static int ApplyCustomDisplay(uint index)
    {
        uint displayId = GetDisplayId();
        EnumCustomDel enumDel = Get<EnumCustomDel>(0xa2072d59);
        NV_CUSTOM_DISPLAY cd = NewCustomDisplay();
        int status = enumDel(displayId, index, ref cd);
        if (status != 0) return status;

        uint[] ids = new uint[] { displayId };
        TryCustomDel tryDel = Get<TryCustomDel>(0x1f7db630);
        status = tryDel(ids, 1, ref cd);
        if (status != 0) return status;

        SaveCustomDel saveDel = Get<SaveCustomDel>(0x49882876);
        status = saveDel(ids, 1, 1, 1);
        if (status != 0)
        {
            Get<RevertCustomDel>(0xcbbd40f0)(ids, 1);
            return status;
        }

        Thread.Sleep(400);
        DisplayModeInfo now = GetCurrentMode();
        int refresh = cd.timing.etc.rr;
        if (refresh == 0 && cd.timing.HTotal > 0 && cd.timing.VTotal > 0)
            refresh = (int)Math.Round(cd.timing.pclk * 10000.0 / (cd.timing.HTotal * cd.timing.VTotal));
        if (now == null || now.Width != (int)cd.width || now.Height != (int)cd.height || Math.Abs(now.Refresh - refresh) > 1)
        {
            Get<RevertCustomDel>(0xcbbd40f0)(ids, 1);
            return -999;
        }
        return 0;
    }

    public static int RevertCustomDisplay()
    {
        try
        {
            uint displayId = GetDisplayId();
            return Get<RevertCustomDel>(0xcbbd40f0)(new uint[] { displayId }, 1);
        }
        catch
        {
            return -1000;
        }
    }

    sealed class ConfigSnapshot : IDisposable
    {
        public IntPtr Paths = IntPtr.Zero;
        public IntPtr Sub = IntPtr.Zero;
        public uint Count;
        public uint DisplayId;

        public static ConfigSnapshot Query(uint displayId)
        {
            ConfigSnapshot snap = new ConfigSnapshot();
            snap.DisplayId = displayId;
            GetConfigDel get = Get<GetConfigDel>(0x11abccf8);
            uint count = 0;
            int status = get(ref count, IntPtr.Zero);
            if (status != 0 || count == 0) { snap.Dispose(); return null; }
            snap.Count = count;
            snap.Paths = Marshal.AllocHGlobal((int)(count * 48));
            for (int i = 0; i < count * 48; i++) Marshal.WriteByte(snap.Paths, i, 0);
            for (uint i = 0; i < count; i++) Marshal.WriteInt32(snap.Paths, (int)(i * 48), (int)NV_PATH_INFO_VER);
            status = get(ref count, snap.Paths);
            if (status != 0) { snap.Dispose(); return null; }
            snap.Count = count;

            int subBytes = 0;
            for (uint i = 0; i < count; i++)
            {
                IntPtr p = IntPtr.Add(snap.Paths, (int)(i * 48));
                uint tc = (uint)Marshal.ReadInt32(p, 8);
                uint flags = (uint)Marshal.ReadInt32(p, 32);
                bool nonNvidia = (flags & NV_NON_NVIDIA) != 0;
                if (tc > 0)
                {
                    subBytes += (int)tc * 24;
                    if (!nonNvidia) subBytes += (int)tc * 128;
                }
                subBytes += 32;
                if (nonNvidia && Marshal.ReadIntPtr(p, 40) == IntPtr.Zero) subBytes += 16;
            }
            snap.Sub = Marshal.AllocHGlobal(subBytes);
            for (int i = 0; i < subBytes; i++) Marshal.WriteByte(snap.Sub, i, 0);
            int cur = 0;
            for (uint i = 0; i < count; i++)
            {
                IntPtr p = IntPtr.Add(snap.Paths, (int)(i * 48));
                uint tc = (uint)Marshal.ReadInt32(p, 8);
                uint flags = (uint)Marshal.ReadInt32(p, 32);
                bool nonNvidia = (flags & NV_NON_NVIDIA) != 0;
                if (nonNvidia && Marshal.ReadIntPtr(p, 40) == IntPtr.Zero)
                {
                    Marshal.WriteIntPtr(p, 40, IntPtr.Add(snap.Sub, cur));
                    cur += 16;
                }
                if (tc > 0)
                {
                    IntPtr targets = IntPtr.Add(snap.Sub, cur);
                    cur += (int)tc * 24;
                    IntPtr details = IntPtr.Zero;
                    if (!nonNvidia)
                    {
                        details = IntPtr.Add(snap.Sub, cur);
                        cur += (int)tc * 128;
                        for (uint j = 0; j < tc; j++)
                        {
                            IntPtr d = IntPtr.Add(details, (int)(j * 128));
                            Marshal.WriteInt32(d, 0, (int)NV_DETAILS_VER);
                            Marshal.WriteIntPtr(IntPtr.Add(targets, (int)(j * 24)), 8, d);
                        }
                    }
                    Marshal.WriteIntPtr(p, 16, targets);
                }
                Marshal.WriteIntPtr(p, 24, IntPtr.Add(snap.Sub, cur));
                cur += 32;
            }

            status = get(ref count, snap.Paths);
            if (status != 0) { snap.Dispose(); return null; }
            snap.Count = count;
            return snap;
        }

        public int ReadScaling()
        {
            for (uint i = 0; i < Count; i++)
            {
                IntPtr p = IntPtr.Add(Paths, (int)(i * 48));
                if (((uint)Marshal.ReadInt32(p, 32) & NV_NON_NVIDIA) != 0) continue;
                uint tc = (uint)Marshal.ReadInt32(p, 8);
                IntPtr targets = Marshal.ReadIntPtr(p, 16);
                for (uint j = 0; j < tc; j++)
                {
                    IntPtr t = IntPtr.Add(targets, (int)(j * 24));
                    uint id = (uint)Marshal.ReadInt32(t, 0);
                    IntPtr details = Marshal.ReadIntPtr(t, 8);
                    if (id == DisplayId && details != IntPtr.Zero)
                        return Marshal.ReadInt32(details, 8);
                }
            }
            return -999;
        }

        public bool PatchScaling(int scaling)
        {
            for (uint i = 0; i < Count; i++)
            {
                IntPtr p = IntPtr.Add(Paths, (int)(i * 48));
                if (((uint)Marshal.ReadInt32(p, 32) & NV_NON_NVIDIA) != 0) continue;
                uint tc = (uint)Marshal.ReadInt32(p, 8);
                IntPtr targets = Marshal.ReadIntPtr(p, 16);
                for (uint j = 0; j < tc; j++)
                {
                    IntPtr t = IntPtr.Add(targets, (int)(j * 24));
                    uint id = (uint)Marshal.ReadInt32(t, 0);
                    IntPtr details = Marshal.ReadIntPtr(t, 8);
                    if (id == DisplayId && details != IntPtr.Zero)
                    {
                        Marshal.WriteInt32(details, 8, scaling);
                        return true;
                    }
                }
            }
            return false;
        }

        public int Apply()
        {
            SetConfigDel set = Get<SetConfigDel>(0x5d8cf8de);
            for (int attempt = 0; attempt < 5; attempt++)
            {
                int status = set(Count, Paths, NV_SAVE_TO_PERSISTENCE);
                if (status == NVAPI_DEVICE_BUSY) { Thread.Sleep(150); continue; }
                return status;
            }
            return NVAPI_DEVICE_BUSY;
        }

        public void Dispose()
        {
            if (Paths != IntPtr.Zero) { Marshal.FreeHGlobal(Paths); Paths = IntPtr.Zero; }
            if (Sub != IntPtr.Zero) { Marshal.FreeHGlobal(Sub); Sub = IntPtr.Zero; }
        }
    }

    public static int GetScaling()
    {
        try
        {
            ConfigSnapshot snap = ConfigSnapshot.Query(GetDisplayId());
            if (snap == null) return -100;
            using (snap) return snap.ReadScaling();
        }
        catch
        {
            return -1000;
        }
    }

    public static int SetScaling(int scaling)
    {
        try
        {
            uint displayId = GetDisplayId();
            int previous;
            ConfigSnapshot snap = ConfigSnapshot.Query(displayId);
            if (snap == null) return -100;
            using (snap)
            {
                previous = snap.ReadScaling();
                if (previous < 0) return previous;
                if (!snap.PatchScaling(scaling)) return -101;
                int status = snap.Apply();
                if (status != 0)
                {
                    snap.PatchScaling(previous);
                    snap.Apply();
                    return status;
                }
            }

            Thread.Sleep(250);
            ConfigSnapshot verify = ConfigSnapshot.Query(displayId);
            if (verify == null) return -102;
            using (verify)
            {
                int actual = verify.ReadScaling();
                if (actual == scaling) return 0;
                verify.PatchScaling(previous);
                verify.Apply();
                return -999;
            }
        }
        catch
        {
            return -1000;
        }
    }
}
'@
}

$script:DisplayModes = [ordered]@{
    fhd = [pscustomobject]@{
        Name        = 'fhd'
        Kind        = 'Custom'
        Width       = 1920
        Height      = 1080
        Refresh     = 160
        Scaling     = 5
        Label       = '1920x1080 @ 160 Hz (16:9 FPS, barras)'
    }
    qhd = [pscustomobject]@{
        Name        = 'qhd'
        Kind        = 'Custom'
        Width       = 2560
        Height      = 1440
        Refresh     = 160
        Scaling     = 5
        Label       = '2560x1440 @ 160 Hz (16:9 sharp, barras)'
    }
    cs = [pscustomobject]@{
        Name        = 'cs'
        Kind        = 'Custom'
        Width       = 1440
        Height      = 1080
        Refresh     = 160
        Scaling     = 2
        Label       = '1440x1080 @ 160 Hz (4:3 para 16:9, FPS)'
    }
    cs1440 = [pscustomobject]@{
        Name        = 'cs1440'
        Kind        = 'Custom'
        Width       = 1920
        Height      = 1440
        Refresh     = 160
        Scaling     = 2
        Label       = '1920x1440 @ 160 Hz (4:3 para 16:9, sharp)'
    }
    uw = [pscustomobject]@{
        Name        = 'uw'
        Kind        = 'Standard'
        Width       = 3440
        Height      = 1440
        Refresh     = 100
        Scaling     = 5
        Label       = '3440x1440 @ 100 Hz (ultrawide nativo)'
    }
}

function Resolve-DisplayTarget {
    [CmdletBinding()]
    param([string]$Name)

    if ([string]::IsNullOrWhiteSpace($Name)) { return $null }
    $key = $Name.Trim().ToLowerInvariant()
    if ($script:DisplayModes.Contains($key)) { return $script:DisplayModes[$key] }
    return $null
}

function Find-CustomDisplay {
    [CmdletBinding()]
    param(
        [object[]]$Displays,
        [int]$Width,
        [int]$Height,
        [int]$Refresh
    )

    $candidates = @($Displays | Where-Object {
        $_.SourceWidth -eq $Width -and
        $_.SourceHeight -eq $Height -and
        [math]::Abs($_.Refresh - $Refresh) -le 1
    })
    if ($candidates.Count -eq 0) { return $null }
    return $candidates |
        Sort-Object @{ Expression = { [math]::Abs($_.Refresh - $Refresh) } }, @{ Expression = { $_.Index } } |
        Select-Object -First 1
}

function Test-DisplayModeMatch {
    [CmdletBinding()]
    param(
        [object]$Mode,
        [int]$Width,
        [int]$Height,
        [int]$Refresh
    )

    if ($null -eq $Mode) { return $false }
    return ($Mode.Width -eq $Width -and
            $Mode.Height -eq $Height -and
            [math]::Abs($Mode.Refresh - $Refresh) -le 1)
}

function Get-DisplayChangeStatusText {
    [CmdletBinding()]
    param([int]$Code)

    switch ($Code) {
        0      { return 'sucesso' }
        -1     { return 'o driver recusou a mudanca' }
        -2     { return 'modo nao suportado pelo driver' }
        -3     { return 'a configuracao nao pode ser gravada' }
        -4     { return 'flags invalidas' }
        -5     { return 'parametro invalido' }
        -6     { return 'configuracao dualview incompativel' }
        -100   { return 'nao foi possivel ler o modo atual' }
        -999   { return 'a verificacao falhou; o modo anterior foi restaurado' }
        default { return ('codigo ' + $Code) }
    }
}

function Get-DisplayScalingName {
    [CmdletBinding()]
    param([int]$Scaling)

    switch ($Scaling) {
        2   { return 'GPU Full-screen' }
        5   { return 'GPU Aspect Ratio' }
        0   { return 'padrao' }
        default { return ('desconhecido (' + $Scaling + ')') }
    }
}

function Get-NvApiStatusText {
    [CmdletBinding()]
    param([int]$Code)

    switch ($Code) {
        0      { return 'sucesso' }
        -1     { return 'erro generico do driver NVIDIA' }
        -5     { return 'argumento invalido' }
        -9     { return 'versao de estrutura incompativel' }
        -108   { return 'driver ocupado' }
        -187   { return 'display NVIDIA invalido' }
        -999   { return 'a verificacao falhou; o estado anterior foi restaurado' }
        -100   { return 'nao foi possivel ler a configuracao do display' }
        -101   { return 'display nao encontrado na configuracao NVIDIA' }
        -102   { return 'nao foi possivel reler a configuracao do display' }
        default { return ('codigo ' + $Code) }
    }
}

function Write-DisplayError {
    param([string]$Message)
    Write-Host ('[ERRO] ' + $Message) -ForegroundColor Red
}

function Write-DisplaySuccess {
    param([string]$Message)
    Write-Host ('[OK] ' + $Message) -ForegroundColor Green
}

function Write-DisplayWarning {
    param([string]$Message)
    Write-Host ('[AVISO] ' + $Message) -ForegroundColor Yellow
}

function Show-CustomModes {
    param([object[]]$Displays)

    if ($null -eq $Displays -or $Displays.Count -eq 0) {
        Write-Host '  (nenhum modo customizado salvo)' -ForegroundColor DarkGray
        return
    }
    foreach ($display in $Displays) {
        Write-Host ('  {0}x{1} @ {2} Hz  (timing {3}x{4})' -f `
            $display.SourceWidth, $display.SourceHeight, $display.Refresh, `
            $display.TimingWidth, $display.TimingHeight) -ForegroundColor Gray
    }
}

function Show-DisplayHelp {
    $mode = $null
    $scaling = $null
    $customDisplays = @()
    $customStatus = 0

    try { $mode = [DisplayNative]::GetCurrentMode() } catch { }
    try { $scaling = [DisplayNative]::GetScaling() } catch { }
    try {
        $result = [DisplayNative]::EnumCustomDisplays()
        $customStatus = $result.Status
        $customDisplays = @($result.Displays)
    } catch { $customStatus = -1000 }

    Write-Host ''
    Write-Host 'display - alterna o modo do monitor principal' -ForegroundColor Cyan
    Write-Host ''
    Write-Host 'Uso:' -ForegroundColor White
    Write-Host '  display fhd     1920x1080 @ 160 Hz  (16:9 FPS, barras laterais)'
    Write-Host '  display qhd     2560x1440 @ 160 Hz  (16:9 sharp, barras laterais)'
    Write-Host '  display cs      1440x1080 @ 160 Hz  (4:3 esticado ate 16:9, FPS)'
    Write-Host '  display cs1440  1920x1440 @ 160 Hz  (4:3 esticado ate 16:9, sharp)'
    Write-Host '  display uw      3440x1440 @ 100 Hz  (ultrawide nativo)'
    Write-Host '  display help    mostra esta ajuda'
    Write-Host ''

    if ($null -ne $mode) {
        Write-Host ('Modo atual: {0}x{1} @ {2} Hz ({3} bpp)' -f $mode.Width, $mode.Height, $mode.Refresh, $mode.BitsPerPel) -ForegroundColor Gray
        Write-Host ('Scaling atual: {0}' -f (Get-DisplayScalingName -Scaling ([int]$scaling))) -ForegroundColor Gray
        Write-Host ('Adaptador principal: {0}' -f $mode.Adapter) -ForegroundColor DarkGray
    }
    Write-Host ''

    Write-Host 'Modos customizados salvos no driver NVIDIA:' -ForegroundColor White
    if ($customStatus -eq 0) {
        Show-CustomModes -Displays $customDisplays
    }
    else {
        Write-Host ('  (nao foi possivel enumerar: {0})' -f (Get-NvApiStatusText -Code $customStatus)) -ForegroundColor Yellow
    }
    Write-Host ''

    Write-Host 'Observacoes:' -ForegroundColor White
    Write-Host '  - display cs e cs1440 usam scaling GPU Full-screen; o desktop fica esticado enquanto um deles estiver ativo.'
    Write-Host '  - display fhd, qhd e uw usam scaling GPU Aspect Ratio (barras no desktop).'
    Write-Host '  - No OSD do monitor, mantenha Aspect Ratio/Original para os modos CS mostrarem barras nas laterais.'
    Write-Host '  - A resolucao ativa nao e gravada como padrao do Windows.'
    Write-Host '  - Requer driver NVIDIA e os modos customizados 160 Hz criados no NVIDIA Control Panel.'
    Write-Host ''
}

function Restore-DisplayState {
    param(
        [object]$OriginalMode,
        [int]$OriginalScaling
    )

    if ($null -ne $OriginalMode) {
        [void][DisplayNative]::SetStandardMode($OriginalMode.Width, $OriginalMode.Height, $OriginalMode.Refresh)
    }
    if ($OriginalScaling -ge 0) {
        [void][DisplayNative]::SetScaling($OriginalScaling)
    }
}

function Set-DisplayTarget {
    [CmdletBinding()]
    param([object]$Target)

    $originalMode = $null
    $originalScaling = -1
    try {
        $originalMode = [DisplayNative]::GetCurrentMode()
        $originalScaling = [DisplayNative]::GetScaling()
    }
    catch {
        Write-DisplayError ('Nao foi possivel ler o estado atual do display: ' + $_.Exception.Message)
        return 1
    }

    if ($Target.Kind -eq 'Custom') {
        $customResult = [DisplayNative]::EnumCustomDisplays()
        if ($customResult.Status -ne 0) {
            Write-DisplayError ('Falha ao enumerar os modos customizados: ' + (Get-NvApiStatusText -Code $customResult.Status))
            return 1
        }

        $custom = Find-CustomDisplay -Displays $customResult.Displays -Width $Target.Width -Height $Target.Height -Refresh $Target.Refresh
        if ($null -eq $custom) {
            Write-DisplayError ('Modo customizado {0}x{1} @ {2} Hz nao encontrado.' -f $Target.Width, $Target.Height, $Target.Refresh)
            Write-Host 'Modos customizados disponiveis:' -ForegroundColor Yellow
            Show-CustomModes -Displays $customResult.Displays
            Write-Host 'Crie o modo no NVIDIA Control Panel (Change resolution > Customize) e tente novamente.' -ForegroundColor Yellow
            return 1
        }

        $status = [DisplayNative]::ApplyCustomDisplay($custom.Index)
        if ($status -ne 0) {
            Write-DisplayError ('Nao foi possivel aplicar o modo customizado: ' + (Get-NvApiStatusText -Code $status))
            [void][DisplayNative]::RevertCustomDisplay()
            Restore-DisplayState -OriginalMode $originalMode -OriginalScaling $originalScaling
            return 1
        }
    }
    else {
        $status = [DisplayNative]::SetStandardMode($Target.Width, $Target.Height, $Target.Refresh)
        if ($status -ne 0) {
            Write-DisplayError ('Nao foi possivel aplicar {0}x{1} @ {2} Hz: {3}' -f `
                $Target.Width, $Target.Height, $Target.Refresh, (Get-DisplayChangeStatusText -Code $status))
            Restore-DisplayState -OriginalMode $originalMode -OriginalScaling $originalScaling
            return 1
        }
    }

    $scalingStatus = [DisplayNative]::SetScaling($Target.Scaling)
    if ($scalingStatus -ne 0) {
        Write-DisplayError ('Nao foi possivel ajustar o scaling: ' + (Get-NvApiStatusText -Code $scalingStatus))
        [void][DisplayNative]::RevertCustomDisplay()
        Restore-DisplayState -OriginalMode $originalMode -OriginalScaling $originalScaling
        return 1
    }

    $now = [DisplayNative]::GetCurrentMode()
    $nowScaling = [DisplayNative]::GetScaling()
    if (-not (Test-DisplayModeMatch -Mode $now -Width $Target.Width -Height $Target.Height -Refresh $Target.Refresh)) {
        Write-DisplayError ('A verificacao pos-aplicacao falhou (modo atual: {0}x{1} @ {2} Hz).' -f $now.Width, $now.Height, $now.Refresh)
        [void][DisplayNative]::RevertCustomDisplay()
        Restore-DisplayState -OriginalMode $originalMode -OriginalScaling $originalScaling
        return 1
    }
    if ($nowScaling -ne $Target.Scaling) {
        Write-DisplayError ('A verificacao do scaling falhou (atual: {0}, esperado: {1}).' -f `
            (Get-DisplayScalingName -Scaling ([int]$nowScaling)), (Get-DisplayScalingName -Scaling ([int]$Target.Scaling)))
        [void][DisplayNative]::RevertCustomDisplay()
        Restore-DisplayState -OriginalMode $originalMode -OriginalScaling $originalScaling
        return 1
    }

    Write-DisplaySuccess ('Resolucao alterada para {0}x{1} @ {2} Hz.' -f $now.Width, $now.Height, $now.Refresh)
    if ($Target.Scaling -eq 2) {
        Write-Host 'CS: 4:3 esticado ate 16:9. O monitor deve estar em Aspect Ratio/Original para mostrar as barras.' -ForegroundColor Gray
    }
    elseif ($Target.Name -eq 'uw') {
        Write-Host 'Ultrawide nativo em 100 Hz.' -ForegroundColor Gray
    }
    else {
        Write-Host 'Desktop: 16:9 centralizado com barras laterais.' -ForegroundColor Gray
    }
    Write-Host ('Scaling: {0}' -f (Get-DisplayScalingName -Scaling ([int]$nowScaling))) -ForegroundColor DarkGray
    return 0
}

function Invoke-DisplayCli {
    param(
        [string]$Command,
        [string[]]$Arguments
    )

    if ($null -ne $Arguments -and $Arguments.Count -gt 0) {
        Write-DisplayError ('Argumento inesperado: ' + ($Arguments -join ' '))
        Show-DisplayHelp
        return 1
    }

    if ([string]::IsNullOrWhiteSpace($Command) -or @('help', '-h', '--help', '?') -contains $Command.ToLowerInvariant()) {
        Show-DisplayHelp
        return 0
    }

    $target = Resolve-DisplayTarget -Name $Command
    if ($null -eq $target) {
        Write-DisplayError ('Modo desconhecido: ' + $Command)
        Show-DisplayHelp
        return 1
    }

    try {
        return (Set-DisplayTarget -Target $target)
    }
    catch {
        Write-DisplayError $_.Exception.Message
        return 1
    }
}

if ($MyInvocation.InvocationName -ne '.') {
    exit (Invoke-DisplayCli -Command $Command -Arguments $Arguments)
}

