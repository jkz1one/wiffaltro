/* Linux ABI qualification fixture. Not part of the shipped game. */
#define _POSIX_C_SOURCE 200809L
#define _DARWIN_C_SOURCE
#include "gdextension_interface.h"
#include "record_lease.h"
#include <fcntl.h>
#include <stddef.h>
#include <string.h>
#include <unistd.h>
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

static GDExtensionBool perform(void *method, GDExtensionConstStringPtr value) {
    /* The fixture may only touch a newly generated QA leaf; actual Mac
       launch must instead bind the exact native Application Support root. */
    char path[4096];
    GDExtensionInt length = utf8(value, NULL, 0);
    if (length < 1 || length >= (GDExtensionInt)sizeof path) return 0;
    if (utf8(value, path, length) != length || memchr(path, 0, (size_t)length)) return 0;
    path[length] = 0;
    const char *leaf = strrchr(path, '/');
    if (path[0] != '/' || !leaf || strcmp(leaf + 1, "CareerBridgeFixture")) return 0;
    int root = open(path, O_RDONLY | O_DIRECTORY | O_NOFOLLOW | O_CLOEXEC);
    if (root < 0) return 0;
    GDExtensionBool result = (GDExtensionBool)(*(LeaseAction *)method)(root);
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
    string_name(&class_name, "CareerLeaseFixture");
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
GDExtensionBool wiffaltro_lease_fixture(GDExtensionInterfaceGetProcAddress get,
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
