package ai.nonagentic.a2ui.compose

import androidx.a2ui.model.protocol.A2uiClientErrorMessage
import androidx.a2ui.model.protocol.A2uiClientEventMessage
import androidx.a2ui.model.protocol.A2uiClientToServerMessage
import androidx.compose.material3.MaterialTheme
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.onAllNodesWithText
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.performClick
import java.io.File
import java.util.concurrent.CopyOnWriteArrayList
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch
import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.RuntimeEnvironment
import org.robolectric.annotation.Config
import org.robolectric.annotation.GraphicsMode

/**
 * Proves the upstream Compose A2UI renderer (`material3-a2ui:1.0.0-alpha03`) renders the committed
 * `fixtures/home-hero.json` surface in a JVM test (Robolectric, no emulator and no GUI).
 */
@RunWith(RobolectricTestRunner::class)
@GraphicsMode(GraphicsMode.Mode.NATIVE)
@Config(sdk = [35], qualifiers = "w1080dp-h2400dp")
class HomeHeroRenderTest {

    @get:Rule val composeRule = createComposeRule()

    /** The fixture exactly as committed: A2UI protocol 1.0 with an inline component list. */
    private fun committedFixture(): JSONObject {
        val path = File(System.getProperty("user.dir"), "../fixtures/home-hero.json")
        return JSONObject(path.readText())
    }

    @Test
    fun committedComponentPayloadsRenderThroughMaterial3A2ui() {
        Material3A2uiHost(RuntimeEnvironment.getApplication()).use { host ->
            val events = CopyOnWriteArrayList<A2uiClientToServerMessage>()
            val collector =
                CoroutineScope(Dispatchers.Default).launch {
                    host.processor.outboundEvents.collect { events.add(it) }
                }
            try {
                val surface = committedFixture()
                host.send(A2ui10Fixture.createSurface(surface, host.catalogId))
                host.send(A2ui10Fixture.updateComponents(surface))

                awaitSurface(host)
                composeRule.setContent {
                    MaterialTheme { Material3A2uiSurface(host = host) }
                }

                composeRule.waitUntil(timeoutMillis = 15_000) {
                    composeRule.onAllNodesWithText("and proves it", substring = true)
                        .fetchSemanticsNodes()
                        .isNotEmpty()
                }

                composeRule.onNodeWithText("AI that finishes the work", substring = true)
                    .assertExists()
                composeRule.onNodeWithText("Explore the design", substring = true).assertExists()

                // The fixture's Button carries an "open" event; a tap must reach outboundEvents.
                composeRule.onNodeWithText("Explore the design", substring = true).performClick()
                composeRule.waitUntil(timeoutMillis = 10_000) {
                    events.any { it is A2uiClientEventMessage }
                }
                composeRule.waitForIdle()
                println("A2UI outbound events after Button click: $events")
                val action =
                    events.filterIsInstance<A2uiClientEventMessage>()
                        .firstOrNull { it.componentId == "act_a1" }
                assertTrue(
                    "expected the fixture Button's event on outboundEvents, got $events",
                    action != null,
                )
                assertEquals("open", action!!.type)
                assertEquals("home-hero-en", action.surfaceId)
                assertEquals("https://conveyor.nonagentic.ai/design/", action.context["url"])
            } finally {
                collector.cancel()
            }
        }
    }

    @Test
    fun committedV1EnvelopeIsRejectedByAlpha03() {
        Material3A2uiHost(RuntimeEnvironment.getApplication()).use { host ->
            val events = CopyOnWriteArrayList<A2uiClientToServerMessage>()
            val collector =
                CoroutineScope(Dispatchers.Default).launch {
                    host.processor.outboundEvents.collect { events.add(it) }
                }
            try {
                // The fixture byte-for-byte: version "1.0", v1_0 catalog id, inline components.
                host.send(committedFixture().toString())

                val deadline = System.currentTimeMillis() + 5_000
                while (events.isEmpty() && System.currentTimeMillis() < deadline) {
                    Thread.sleep(25)
                }

                assertTrue(
                    "no surface may be created from a v1.0 envelope",
                    host.processor.activeSurfaces.value.isEmpty(),
                )
                val error = events.filterIsInstance<A2uiClientErrorMessage>().firstOrNull()
                assertTrue(
                    "expected an outbound A2uiClientErrorMessage, got $events",
                    error != null,
                )
                println("A2UI alpha03 rejection of the committed v1.0 fixture: ${error?.message}")
                assertTrue(
                    "unexpected error text: ${error?.message}",
                    error!!.message.contains("Unsupported protocol version: 1.0"),
                )
            } finally {
                collector.cancel()
            }
        }
    }

    private fun awaitSurface(host: Material3A2uiHost) {
        val deadline = System.currentTimeMillis() + 10_000
        while (host.processor.activeSurfaces.value.isEmpty() &&
            System.currentTimeMillis() < deadline
        ) {
            Thread.sleep(20)
        }
        assertTrue(
            "the material3-a2ui processor did not create the fixture surface",
            host.processor.activeSurfaces.value.isNotEmpty(),
        )
    }
}
