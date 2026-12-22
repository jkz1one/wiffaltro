/* Mac Career lease bridge. The Linux fixture is a separate compile flavor. */
#define _POSIX_C_SOURCE 200809L
#define _DARWIN_C_SOURCE
#include "gdextension_interface.h"
#include "record_lease.h"
#include <fcntl.h>
#include <stddef.h>
#include <pwd.h>
#include <stdio.h>
#include <sys/stat.h>
#include <string.h>
#include <unistd.h>
#if defined(WIFF_CAREER_LEASE_FIXTURE)
#define LEASE_CLASS "CareerLeaseFixture"
#define LEASE_ENTRY wiffaltro_lease_fixture
#elif defined(__APPLE__)
#define LEASE_CLASS "WiffaltroMacCareerLease"
#define LEASE_ENTRY wiffaltro_mac_career_lease
#else
#error The shipped Career lease bridge is Mac-only.
#endif

typedef union { max_align_t alignment; char bytes[32]; } Storage;
typedef int (*LeaseAction)(int);
static GDExtensionClassLibraryPtr library;
static GDExtensionInterfaceClassdbRegisterExtensionClass4 register_class;
static GDExtensionInterfaceClassdbUnregisterExtensionClass unregister_class;
static GDExtensionInterfaceClassdbRegisterExtensionClassMethod register_method;
static GDExtensionInterfaceStringNameNewWithUtf8Chars string_name;
static GDExtensionInterfaceStringToUtf8Chars utf8;
static GDExtensionInterfaceStringNewWithUtf8Chars string_new;
static GDExtensionInterfaceVariantGetType variant_type;
static GDExtensionInterfaceVariantDestroy destroy_variant;
static GDExtensionTypeFromVariantConstructorFunc string_from_variant;
static GDExtensionVariantFromTypeConstructorFunc bool_to_variant;
static GDExtensionPtrDestructor free_name, free_string;
static Storage class_name, parent, hint;
static Storage names[3];
static LeaseAction ops[] = {wiff_career_lease_acquire,wiff_career_lease_held,wiff_career_lease_parent_alive};

#if !defined(WIFF_CAREER_LEASE_FIXTURE)
/* Only the new game's fixed profile can be touched, never a legacy slot.
   Resolve the home from the effective OS account, not HOME or client argv. */
static int private_application_support(int fd) {
    struct stat st;
    return fstat(fd, &st) == 0 && S_ISDIR(st.st_mode) && st.st_uid == geteuid() &&
        (st.st_mode & 0022) == 0;
}

static int open_component(int fd, const char *name) {
    return openat(fd, name, O_RDONLY | O_DIRECTORY | O_NOFOLLOW | O_CLOEXEC);
}

static int open_mac_profile(const char *requested, int prepare) {
    static const char leaf[] = "WiffaltroCareerMac-v1";
    struct passwd account, *returned = NULL;
    char record[16384], expected[4096];
    if (getpwuid_r(geteuid(), &account, record, sizeof record, &returned) != 0 ||
        !returned || !account.pw_dir || account.pw_dir[0] != '/') return -1;
    int length = snprintf(expected, sizeof expected, "%s/Library/Application Support/%s", account.pw_dir, leaf);
    if (length < 1 || length >= (int)sizeof expected || strcmp(requested, expected)) return -1;

    int home = open(account.pw_dir, O_RDONLY | O_DIRECTORY | O_NOFOLLOW | O_CLOEXEC);
    if (home < 0) return -1;
    int library_dir = private_application_support(home) ? open_component(home, "Library") : -1;
    close(home);
    if (library_dir < 0) return -1;
    int support = private_application_support(library_dir) ?
        open_component(library_dir, "Application Support") : -1;
    close(library_dir);
    if (support < 0) return -1;
    int root = -1;
    if (private_application_support(support)) {
        /* Godot may have created this exact new leaf before main scene at
           its usual filesystem mode. Only the normal owner makes it private;
           the worker never creates directories or modifies permissions. */
        if (prepare) (void)mkdirat(support, leaf, 0700);
        root = open_component(support, leaf);
        if (root >= 0 && (!private_application_support(root) || (prepare && fchmod(root, 0700)))) {
            close(root);
            root = -1;
        }
    }
    close(support);
    return root;
}
#endif

static GDExtensionBool perform(void *method, GDExtensionConstStringPtr value) {
    char path[4096];
    GDExtensionInt length = utf8(value, NULL, 0);
    if (length < 1 || length >= (GDExtensionInt)sizeof path) return 0;
    if (utf8(value, path, length) != length || memchr(path, 0, (size_t)length)) return 0;
    path[length] = 0;
#if defined(WIFF_CAREER_LEASE_FIXTURE)
    const char *leaf = strrchr(path, '/');
    if (path[0] != '/' || !leaf || strcmp(leaf + 1, "CareerBridgeFixture")) return 0;
    int root = open(path, O_RDONLY | O_DIRECTORY | O_NOFOLLOW | O_CLOEXEC);
#else
    int root = open_mac_profile(path, method == &ops[0]);
#endif
    if (root < 0) return 0;
    GDExtensionBool result = (GDExtensionBool)(*(LeaseAction *)method)(root);
    /* Match the installed Linux launcher. Godot writes subsequent Career
       files in this process, and native recovery only accepts private slots. */
    if (result && method == &ops[0]) umask(0077);
    close(root);
    return result;
}
static void call(void *method, GDExtensionClassInstancePtr instance, const GDExtensionConstVariantPtr *arg,
                 GDExtensionInt count, GDExtensionVariantPtr result, GDExtensionCallError *error) {
    (void)instance;
    GDExtensionBool allowed = 0;
    *error = (GDExtensionCallError){.error = GDEXTENSION_CALL_OK};
    if (count < 1) error->error = GDEXTENSION_CALL_ERROR_TOO_FEW_ARGUMENTS;
    else if (count > 1) error->error = GDEXTENSION_CALL_ERROR_TOO_MANY_ARGUMENTS;
    else if (variant_type(arg[0]) != GDEXTENSION_VARIANT_TYPE_STRING) {
        error->error = GDEXTENSION_CALL_ERROR_INVALID_ARGUMENT;
        error->expected = GDEXTENSION_VARIANT_TYPE_STRING;
    } else {
        Storage value;
        string_from_variant(&value, (GDExtensionVariantPtr)arg[0]);
        allowed = perform(method, &value);
        free_string(&value);
    }
    destroy_variant(result);
    bool_to_variant(result, &allowed);
}
static void ptrcall(void *method, GDExtensionClassInstancePtr instance,
                    const GDExtensionConstTypePtr *arg, GDExtensionTypePtr result) {
    (void)instance;
    *(GDExtensionBool *)result = perform(method, arg[0]);
}
static void free_instance(void *data, GDExtensionClassInstancePtr instance) {
    (void)data; (void)instance;
}
static void start(void *data, GDExtensionInitializationLevel level) {
    (void)data;
    if (level != GDEXTENSION_INITIALIZATION_SCENE) return;
    string_name(&class_name, LEASE_CLASS);
    string_name(&parent, "Object");
    string_name(&hint, "");
    register_class(library, &class_name, &parent, &(GDExtensionClassCreationInfo4){
        .is_abstract = 1, .is_exposed = 1, .free_instance_func = free_instance
    });
    const char *labels[] = {"acquire", "owned", "worker"};
    for (size_t n = 0; n < 3; n++) {
        string_name(&names[n], labels[n]);
        GDExtensionPropertyInfo output = {.type=GDEXTENSION_VARIANT_TYPE_BOOL,.name=&hint,.class_name=&hint};
        GDExtensionPropertyInfo input = {.type=GDEXTENSION_VARIANT_TYPE_STRING,.name=&hint,.class_name=&hint};
        Storage empty_string;
        /* Construct a real empty Godot String for the hint field (see bind). */
        string_new(&empty_string, "");
        input.hint_string = output.hint_string = &empty_string;
        GDExtensionClassMethodArgumentMetadata meta = GDEXTENSION_METHOD_ARGUMENT_METADATA_NONE;
        GDExtensionClassMethodInfo method = {
            .name=&names[n], .method_userdata=&ops[n], .call_func=call, .ptrcall_func=ptrcall,
            .method_flags=GDEXTENSION_METHOD_FLAG_STATIC|GDEXTENSION_METHOD_FLAG_NORMAL,
            .has_return_value=1, .return_value_info=&output, .argument_count=1,
            .arguments_info=&input,.arguments_metadata=&meta
        };
        register_method(library, &class_name, &method);
        free_string(&empty_string);
    }
}
static void stop(void *data, GDExtensionInitializationLevel level) {
    (void)data;
    if (level != GDEXTENSION_INITIALIZATION_SCENE) return;
    wiff_career_lease_release();
    unregister_class(library, &class_name);
    for (size_t i = 0; i < 3; i++) free_name(&names[i]);
    free_name(&hint); free_name(&class_name); free_name(&parent);
}
#define LOAD(v,T,n) T fn_##v = (T)(void (*)(void))get(n); if (!fn_##v) return 0; v = fn_##v
GDExtensionBool LEASE_ENTRY(GDExtensionInterfaceGetProcAddress get,
    GDExtensionClassLibraryPtr lib, GDExtensionInitialization *init) {
    library = lib;
    LOAD(register_class,GDExtensionInterfaceClassdbRegisterExtensionClass4,"classdb_register_extension_class4");
    LOAD(unregister_class,GDExtensionInterfaceClassdbUnregisterExtensionClass,"classdb_unregister_extension_class");
    LOAD(register_method,GDExtensionInterfaceClassdbRegisterExtensionClassMethod,"classdb_register_extension_class_method");
    LOAD(string_name,GDExtensionInterfaceStringNameNewWithUtf8Chars,"string_name_new_with_utf8_chars");
    LOAD(string_new,GDExtensionInterfaceStringNewWithUtf8Chars,"string_new_with_utf8_chars");
    LOAD(utf8,GDExtensionInterfaceStringToUtf8Chars,"string_to_utf8_chars");
    LOAD(variant_type,GDExtensionInterfaceVariantGetType,"variant_get_type");
    LOAD(destroy_variant,GDExtensionInterfaceVariantDestroy,"variant_destroy");
    GDExtensionInterfaceGetVariantToTypeConstructor to = (GDExtensionInterfaceGetVariantToTypeConstructor)(void (*)(void))get("get_variant_to_type_constructor");
    GDExtensionInterfaceGetVariantFromTypeConstructor from = (GDExtensionInterfaceGetVariantFromTypeConstructor)(void (*)(void))get("get_variant_from_type_constructor");
    GDExtensionInterfaceVariantGetPtrDestructor destructor = (GDExtensionInterfaceVariantGetPtrDestructor)(void (*)(void))get("variant_get_ptr_destructor");
    if (!to || !from || !destructor) return 0;
    string_from_variant = to(GDEXTENSION_VARIANT_TYPE_STRING);
    bool_to_variant = from(GDEXTENSION_VARIANT_TYPE_BOOL);
    free_name = destructor(GDEXTENSION_VARIANT_TYPE_STRING_NAME);
    free_string = destructor(GDEXTENSION_VARIANT_TYPE_STRING);
    if (!string_from_variant || !bool_to_variant || !free_name || !free_string) return 0;
    *init = (GDExtensionInitialization){.minimum_initialization_level=GDEXTENSION_INITIALIZATION_SCENE,
        .initialize=start,.deinitialize=stop};
    return 1;
}
