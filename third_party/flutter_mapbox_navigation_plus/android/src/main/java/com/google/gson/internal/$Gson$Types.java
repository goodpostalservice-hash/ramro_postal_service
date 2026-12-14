package com.google.gson.internal;

import java.lang.reflect.Type;

/**
 * Binary compatibility bridge for Mapbox SDK Services 7.1.0.
 *
 * Gson 2.13 renamed this internal class to {@link GsonTypes}. Mapbox's
 * SingleElementSafeListTypeAdapter still links the old class name at runtime.
 */
public final class $Gson$Types {
    private $Gson$Types() {
    }

    public static Type getCollectionElementType(Type context, Class<?> contextRawType) {
        return GsonTypes.getCollectionElementType(context, contextRawType);
    }
}
