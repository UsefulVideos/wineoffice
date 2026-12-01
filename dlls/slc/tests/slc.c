/*
 * Copyright 2014 Sebastian Lackner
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

#include "windef.h"
#include "winbase.h"
#include "winerror.h"

#include "slpublic.h"
#include "slerror.h"

#include <wine/test.h>

static void test_SLGetWindowsInformationDWORD(void)
{
    DWORD value;
    HRESULT res;

    res = SLGetWindowsInformationDWORD(L"Nonexistent-License-Value", NULL);
    ok(res == E_INVALIDARG, "expected E_INVALIDARG, got %08lx\n", res);

    res = SLGetWindowsInformationDWORD(NULL, &value);
    ok(res == E_INVALIDARG, "expected E_INVALIDARG, got %08lx\n", res);

    value = 0xdeadbeef;
    res = SLGetWindowsInformationDWORD(L"Nonexistent-License-Value", &value);
    ok(res == SL_E_VALUE_NOT_FOUND, "expected SL_E_VALUE_NOT_FOUND, got %08lx\n", res);
    ok(value == 0xdeadbeef, "expected value = 0xdeadbeef, got %lu\n", value);

    value = 0xdeadbeef;
    res = SLGetWindowsInformationDWORD(L"", &value);
    ok(res == SL_E_RIGHT_NOT_GRANTED || broken(res == 0xd000000d) /* Win 8 */,
       "expected SL_E_RIGHT_NOT_GRANTED, got %08lx\n", res);
    ok(value == 0xdeadbeef, "expected value = 0xdeadbeef, got %lu\n", value);

    value = 0xdeadbeef;
    res = SLGetWindowsInformationDWORD(L"Kernel-MUI-Language-Allowed", &value);
    ok(res == SL_E_DATATYPE_MISMATCHED, "expected SL_E_DATATYPE_MISMATCHED, got %08lx\n", res);
    ok(value == 0xdeadbeef, "expected value = 0xdeadbeef, got %lu\n", value);

    value = 0xdeadbeef;
    res = SLGetWindowsInformationDWORD(L"Kernel-MUI-Number-Allowed", &value);
    ok(res == S_OK, "expected S_OK, got %lu\n", res);
    ok(value != 0xdeadbeef, "expected value != 0xdeadbeef\n");
}

static void test_SLGetWindowsInformation(void)
{
    SLDATATYPE type;
    UINT size;
    LPBYTE data;
    HRESULT res;

    res = SLGetWindowsInformation(NULL, &type, &size, &data);
    ok(res == E_INVALIDARG, "expected E_INVALIDARG, got %#lx\n", res);
    res = SLGetWindowsInformation(L"Kernel-MUI-Number-Allowed", &type, NULL, &data);
    ok(res == E_INVALIDARG, "expected E_INVALIDARG, got %#lx\n", res);
    res = SLGetWindowsInformation(L"Kernel-MUI-Number-Allowed", &type, &size, NULL);
    ok(res == E_INVALIDARG, "expected E_INVALIDARG, got %#lx\n", res);

    type = SL_DATA_BINARY;
    size = 0xdeadbeef;
    data = (LPBYTE)0xdeadbeef;
    res = SLGetWindowsInformation(L"Nonexistent-License-Value", &type, &size, &data);
    ok(res == SL_E_VALUE_NOT_FOUND, "expected SL_E_VALUE_NOT_FOUND, got %#lx\n", res);
    ok(type == SL_DATA_BINARY, "expected unchanged type, got %u\n", type);
    ok(size == 0xdeadbeef, "expected unchanged size, got %u\n", size);
    ok(data == (LPBYTE)0xdeadbeef, "expected unchanged data pointer, got %p\n", data);

    res = SLGetWindowsInformation(L"", &type, &size, &data);
    ok(res == SL_E_RIGHT_NOT_GRANTED, "expected SL_E_RIGHT_NOT_GRANTED, got %#lx\n", res);

    type = SL_DATA_NONE;
    size = 0;
    data = NULL;
    res = SLGetWindowsInformation(L"Kernel-MUI-Language-Allowed", &type, &size, &data);
    ok(res == S_OK, "expected S_OK, got %#lx\n", res);
    if (SUCCEEDED(res))
    {
        ok(type == SL_DATA_SZ, "expected SL_DATA_SZ, got %u\n", type);
        ok(size == sizeof(WCHAR), "expected size %u, got %u\n", (UINT)sizeof(WCHAR), size);
        ok(data != NULL, "expected non-NULL data\n");
        if (data)
        {
            ok(*(WCHAR *)data == 0, "expected an empty string\n");
            LocalFree(data);
        }
    }

    type = SL_DATA_NONE;
    size = 0;
    data = NULL;
    res = SLGetWindowsInformation(L"Kernel-MUI-Number-Allowed", NULL, &size, &data);
    ok(res == S_OK, "expected S_OK, got %#lx\n", res);
    if (SUCCEEDED(res))
    {
        ok(size == sizeof(DWORD), "expected size %u, got %u\n", (UINT)sizeof(DWORD), size);
        ok(data != NULL, "expected non-NULL data\n");
        if (data)
        {
            ok(*(DWORD *)data != 0xdeadbeef, "expected a valid DWORD\n");
            LocalFree(data);
        }
    }
}


START_TEST(slc)
{
    test_SLGetWindowsInformationDWORD();
    test_SLGetWindowsInformation();
}
