package ai.nonagentic.a2ui.compose

import android.content.Context
import androidx.a2ui.compose.runtime.A2uiMessageProcessor
import androidx.a2ui.compose.runtime.A2uiMessageParser
import androidx.a2ui.compose.ui.catalog.A2uiBasicCatalogV1
import androidx.a2ui.model.processor.processInput
import androidx.compose.material3.a2ui.A2uiSurface
import androidx.compose.material3.a2ui.catalog.MaterialA2uiBasicCatalogV1Defaults
import androidx.compose.material3.a2ui.catalog.materialA2uiBasicCatalogV1
import androidx.compose.runtime.Composable
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.ui.Modifier
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.cancel
import kotlinx.coroutines.launch
import org.json.JSONObject

/**
 * Hosts the upstream Material 3 A2UI renderer on a JVM.
 *
 * It owns the upstream catalog, the message processor and the processing loop, so a test can push
 * committed A2UI messages in and compose [Material3A2uiSurface] over the resulting surface.
 */
class Material3A2uiHost(context: Context) : AutoCloseable {

    private val catalog =
        materialA2uiBasicCatalogV1(
            image = MaterialA2uiBasicCatalogV1Defaults.image { _, _, _, _, _ -> },
            video = MaterialA2uiBasicCatalogV1Defaults.video { _, _, _ -> },
            audioPlayer = MaterialA2uiBasicCatalogV1Defaults.audioPlayer { _, _, _, _ -> },
            functions = A2uiBasicCatalogV1.Functions(context),
        )

    /** The catalog id this renderer declares to an agent. */
    val catalogId: String = catalog.id

    // The factory function lives in androidx.a2ui.compose.runtime; its return type is the
    // androidx.a2ui.model.processor.A2uiMessageProcessor interface (inferred here).
    val processor = A2uiMessageProcessor(catalogs = listOf(catalog))

    private val scope = CoroutineScope(SupervisorJob() + Dispatchers.Default)

    init {
        scope.launch { processor.collectMessages() }
    }

    /** Parses one A2UI JSON message and enqueues it for the processor. */
    fun send(messageJson: String) {
        processor.processInput(A2uiMessageParser(), messageJson)
    }

    override fun close() {
        scope.cancel()
    }
}

/** Renders the first active surface, if any, with the upstream Material 3 composable. */
@Composable
fun Material3A2uiSurface(host: Material3A2uiHost, modifier: Modifier = Modifier) {
    val surfaces by host.processor.activeSurfaces.collectAsState()
    surfaces.firstOrNull()?.let { surface ->
        A2uiSurface(surfaceModel = surface, modifier = modifier)
    }
}

/**
 * Converts a committed A2UI 1.0 fixture envelope into the two messages the upstream
 * `material3-a2ui:1.0.0-alpha03` parser accepts.
 *
 * alpha03 is a v0.9 renderer: its parser supports only protocol versions `v0.9`/`v0.9.1` and its
 * basic catalog declares `.../v0_9/catalogs/basic/catalog.json`. It also ignores `components`
 * inside `createSurface` and expects a separate `updateComponents` message. This adapter changes
 * only the envelope (protocol version, catalog id, and message split); the component payloads are
 * passed through untouched. See `compose/README.md` for the evidence of the v1.0 rejection.
 */
object A2ui10Fixture {

    fun createSurface(fixture: JSONObject, catalogId: String): String {
        val createSurface = fixture.getJSONObject("createSurface")
        val message =
            JSONObject()
                .put("version", "v0.9")
                .put(
                    "createSurface",
                    JSONObject()
                        .put("surfaceId", createSurface.getString("surfaceId"))
                        .put("catalogId", catalogId),
                )
        return message.toString()
    }

    fun updateComponents(fixture: JSONObject): String {
        val createSurface = fixture.getJSONObject("createSurface")
        val message =
            JSONObject()
                .put("version", "v0.9")
                .put(
                    "updateComponents",
                    JSONObject()
                        .put("surfaceId", createSurface.getString("surfaceId"))
                        .put("components", createSurface.getJSONArray("components")),
                )
        return message.toString()
    }
}
