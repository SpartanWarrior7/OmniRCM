using System.Runtime.InteropServices;

namespace OmniRCM.Diagnostics;

internal static partial class UsbDevices
{
    private const string UsbEnumerator = "USB";
    private const string RcmInstanceIdPrefix = @"USB\VID_0955&PID_7321\";
    private const uint FilterEnumerator = 0x00000001;
    private const uint FilterPresent = 0x00000100;
    private const uint BufferSmall = 0x1A;

    public static unsafe (bool Present, uint Result) CheckRcmPresence()
    {
        const uint flags = FilterEnumerator | FilterPresent;

        // USB devices may appear between sizing the buffer and reading the list.
        for (int attempt = 0; attempt < 3; attempt++)
        {
            uint result = GetDeviceIdListSize(out uint length, UsbEnumerator, flags);
            if (result != 0)
                return (false, result);

            var buffer = new char[length];
            fixed (char* deviceIds = buffer)
                result = GetDeviceIdList(UsbEnumerator, deviceIds, length, flags);

            if (result != BufferSmall)
                return (result == 0 && ContainsRcmDevice(buffer), result);
        }

        return (false, BufferSmall);
    }

    private static bool ContainsRcmDevice(ReadOnlySpan<char> deviceIds)
    {
        foreach (Range range in deviceIds.Split('\0'))
        {
            var deviceId = deviceIds[range];
            if (deviceId.IsEmpty)
                break;

            if (deviceId.StartsWith(RcmInstanceIdPrefix, StringComparison.OrdinalIgnoreCase))
                return true;
        }

        return false;
    }

    [LibraryImport("cfgmgr32.dll", EntryPoint = "CM_Get_Device_ID_List_SizeW",
        StringMarshalling = StringMarshalling.Utf16)]
    private static partial uint GetDeviceIdListSize(out uint length, string filter, uint flags);

    [LibraryImport("cfgmgr32.dll", EntryPoint = "CM_Get_Device_ID_ListW",
        StringMarshalling = StringMarshalling.Utf16)]
    private static unsafe partial uint GetDeviceIdList(string filter, char* buffer, uint length, uint flags);
}
