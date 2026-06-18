#include "ruby.h"
#include "validator.h"

void
Init_senko(void)
{
    VALUE mSenko = rb_define_module("Senko");
    VALUE mNative = rb_define_module_under(mSenko, "Native");

    rb_define_singleton_method(mNative, "type_mask", senko_native_type_mask, 1);
    rb_define_singleton_method(mNative, "string_length", senko_native_string_length, 1);
    rb_define_singleton_method(mNative, "numeric_lte?", senko_native_numeric_lte, 2);
    rb_define_singleton_method(mNative, "numeric_lt?", senko_native_numeric_lt, 2);
    rb_define_singleton_method(mNative, "numeric_gte?", senko_native_numeric_gte, 2);
    rb_define_singleton_method(mNative, "numeric_gt?", senko_native_numeric_gt, 2);
    rb_define_singleton_method(mNative, "unique_array?", senko_native_unique_array_p, 1);
}
