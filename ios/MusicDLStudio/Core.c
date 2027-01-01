#include <Python/Python.h>
#include <string.h>
#include "Core.h"

// Called serially by PythonCatalog. Only the bundled studio_core module runs.
char *studio_search(const char *home, const char *payload) {
    if (!Py_IsInitialized()) {
        PyConfig config;
        PyConfig_InitIsolatedConfig(&config);
        config.write_bytecode = 0;
        config.install_signal_handlers = 0;
        PyStatus status = PyConfig_SetBytesString(&config, &config.home, home);
        if (!PyStatus_Exception(status)) status = Py_InitializeFromConfig(&config);
        PyConfig_Clear(&config);
        if (PyStatus_Exception(status)) {
            fprintf(stderr, "Python initialization failed: %s\n", status.err_msg ?: "unknown");
            return NULL;
        }
        PyEval_SaveThread();
    }
    PyGILState_STATE gil = PyGILState_Ensure();
    PyObject *module = PyImport_ImportModule("studio_core");
    PyObject *result = module ? PyObject_CallMethod(module, "search", "s", payload) : NULL;
    const char *text = result ? PyUnicode_AsUTF8(result) : NULL;
    char *copy = text ? strdup(text) : NULL;
    if (PyErr_Occurred()) PyErr_Print();
    Py_XDECREF(result);
    Py_XDECREF(module);
    PyGILState_Release(gil);
    return copy;
}
