/*
 *
 * Copyright 2008 Alistair Leslie-Hughes
 *
 * This library is free software; you can redistribute it and/or
 * modify it under the terms of the GNU Lesser General Public
 * License as published by the Free Software Foundation; either
 * version 2.1 of the License, or (at your option) any later version.
 *
 * This library is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the GNU
 * Lesser General Public License for more details.
 *
 * You should have received a copy of the GNU Lesser General Public
 * License along with this library; if not, write to the Free Software
 * Foundation, Inc., 51 Franklin St, Fifth Floor, Boston, MA 02110-1301, USA
 */

#include <stdarg.h>

#include "ntstatus.h"
#include "windef.h"
#include "winbase.h"
#include "winternl.h"
#include "wine/debug.h"

#include "slpublic.h"
#include "slerror.h"

WINE_DEFAULT_DEBUG_CHANNEL(slc);

static HRESULT slc_query_status_to_hresult(NTSTATUS status)
{
    if (status == STATUS_OBJECT_NAME_NOT_FOUND)
        return SL_E_VALUE_NOT_FOUND;
    if (status == STATUS_ACCESS_DENIED)
        return SL_E_RIGHT_NOT_GRANTED;
    return E_FAIL;
}

HRESULT WINAPI SLGetWindowsInformation(LPCWSTR name, SLDATATYPE *type, UINT *value_size, LPBYTE *value_data)
{
    UNICODE_STRING nameW;
    LPBYTE data;
    NTSTATUS status;
    ULONG data_type, data_size;

    TRACE("(%s %p %p %p)\n", debugstr_w(name), type, value_size, value_data);

    if (!name || !value_size || !value_data)
        return E_INVALIDARG;
    if (!name[0])
        return SL_E_RIGHT_NOT_GRANTED;

    RtlInitUnicodeString(&nameW, name);
    status = NtQueryLicenseValue(&nameW, &data_type, NULL, 0, &data_size);
    if (status != STATUS_BUFFER_TOO_SMALL && status != STATUS_SUCCESS)
        return slc_query_status_to_hresult(status);

    switch (data_type)
    {
    case SL_DATA_NONE:
    case SL_DATA_SZ:
    case SL_DATA_DWORD:
    case SL_DATA_BINARY:
    case SL_DATA_MULTI_SZ:
    case SL_DATA_SUM:
        break;
    default:
        return SL_E_DATATYPE_MISMATCHED;
    }

    if (!(data = LocalAlloc(LMEM_FIXED, data_size ? data_size : 1)))
        return E_OUTOFMEMORY;

    status = NtQueryLicenseValue(&nameW, &data_type, data, data_size, &data_size);
    if (status)
    {
        LocalFree(data);
        return slc_query_status_to_hresult(status);
    }

    if (type)
        *type = data_type;
    *value_size = data_size;
    *value_data = data;
    return S_OK;
}

HRESULT WINAPI SLGetWindowsInformationDWORD(LPCWSTR lpszValueName, LPDWORD pdwValue)
{
    UNICODE_STRING nameW;
    NTSTATUS status;
    ULONG type, len;
    DWORD value;

    TRACE("(%s)\n", debugstr_w(lpszValueName) );

    if (!lpszValueName || !pdwValue)
        return E_INVALIDARG;
    if (!lpszValueName[0])
        return SL_E_RIGHT_NOT_GRANTED;

    RtlInitUnicodeString( &nameW, lpszValueName );
    status = NtQueryLicenseValue( &nameW, &type, &value, sizeof(value), &len );

    if (status == STATUS_OBJECT_NAME_NOT_FOUND)
        return SL_E_VALUE_NOT_FOUND;
    if (status != STATUS_SUCCESS && status != STATUS_BUFFER_TOO_SMALL)
        return slc_query_status_to_hresult(status);
    if (type != REG_DWORD || len != sizeof(value))
        return SL_E_DATATYPE_MISMATCHED;
    if (status)
        return E_FAIL;

    *pdwValue = value;
    return S_OK;
}
