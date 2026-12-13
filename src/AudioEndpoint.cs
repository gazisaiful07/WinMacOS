using System;
using System.Runtime.InteropServices;

namespace WinMacOS {
    public static class AudioEndpoint {
        [ComImport, Guid("BCDE0395-E52F-467C-8E3D-C4579291692E")]
        private class Enumerator { }
        [ComImport, InterfaceType(ComInterfaceType.InterfaceIsIUnknown), Guid("A95664D2-9614-4F35-A746-DE8DB63617E6")]
        private interface IDevices {
            [PreserveSig] int EnumAudioEndpoints(int flow, uint mask, out IntPtr devices);
            [PreserveSig] int GetDefaultAudioEndpoint(int flow, int role, out IDevice device);
        }
        [ComImport, InterfaceType(ComInterfaceType.InterfaceIsIUnknown), Guid("D666063F-1587-4E43-81F1-B948E807363F")]
        private interface IDevice {
            [PreserveSig] int Activate(ref Guid iid, uint context, IntPtr parameters, [MarshalAs(UnmanagedType.IUnknown)] out object endpoint);
        }
        [ComImport, InterfaceType(ComInterfaceType.InterfaceIsIUnknown), Guid("5CDF2C82-841E-4546-9722-0CF74078229A")]
        private interface IVolume {
            [PreserveSig] int RegisterControlChangeNotify(IntPtr callback);
            [PreserveSig] int UnregisterControlChangeNotify(IntPtr callback);
            [PreserveSig] int GetChannelCount(out uint count);
            [PreserveSig] int SetMasterVolumeLevel(float level, ref Guid context);
            [PreserveSig] int SetMasterVolumeLevelScalar(float level, ref Guid context);
            [PreserveSig] int GetMasterVolumeLevel(out float level);
            [PreserveSig] int GetMasterVolumeLevelScalar(out float level);
            [PreserveSig] int SetChannelVolumeLevel(uint channel, float level, ref Guid context);
            [PreserveSig] int SetChannelVolumeLevelScalar(uint channel, float level, ref Guid context);
            [PreserveSig] int GetChannelVolumeLevel(uint channel, out float level);
            [PreserveSig] int GetChannelVolumeLevelScalar(uint channel, out float level);
            [PreserveSig] int SetMute([MarshalAs(UnmanagedType.Bool)] bool mute, ref Guid context);
            [PreserveSig] int GetMute([MarshalAs(UnmanagedType.Bool)] out bool mute);
        }
        public sealed class Snapshot {
            public int Percent { get; private set; }
            public bool Muted { get; private set; }
            public Snapshot(int percent,bool muted) { Percent=percent; Muted=muted; }
        }
        private static T WithVolume<T>(Func<IVolume,T> action) {
            object enumerator=null, endpoint=null; IDevice device=null;
            try {
                enumerator=new Enumerator();
                Marshal.ThrowExceptionForHR(((IDevices)enumerator).GetDefaultAudioEndpoint(0,1,out device));
                Guid iid=typeof(IVolume).GUID;
                Marshal.ThrowExceptionForHR(device.Activate(ref iid,23,IntPtr.Zero,out endpoint));
                return action((IVolume)endpoint);
            } finally {
                if(endpoint!=null) Marshal.ReleaseComObject(endpoint);
                if(device!=null) Marshal.ReleaseComObject(device);
                if(enumerator!=null) Marshal.ReleaseComObject(enumerator);
            }
        }
        private static Snapshot Read(IVolume volume) {
            float level; bool mute;
            Marshal.ThrowExceptionForHR(volume.GetMasterVolumeLevelScalar(out level));
            Marshal.ThrowExceptionForHR(volume.GetMute(out mute));
            return new Snapshot((int)Math.Round(level*100),mute);
        }
        public static Snapshot Get() { return WithVolume(v=>Read(v)); }
        public static Snapshot SetPercent(int percent) {
            if(percent<0 || percent>100) throw new ArgumentOutOfRangeException("percent");
            return WithVolume(v=>{ Guid id=Guid.Empty; Marshal.ThrowExceptionForHR(v.SetMasterVolumeLevelScalar(percent/100f,ref id)); return Read(v); });
        }
        public static Snapshot ToggleMute() {
            return WithVolume(v=>{bool mute; Guid id=Guid.Empty; Marshal.ThrowExceptionForHR(v.GetMute(out mute)); Marshal.ThrowExceptionForHR(v.SetMute(!mute,ref id)); return Read(v);});
        }
    }
}
