// SpringBehavior: a Behavior that moves a property on a spring from Theme's motion tokens (Theme.springSnappy,
// springSmooth, springBouncy, springGentle), for properties that have no other Behavior. Under reduced motion the
// Behavior is off, so the property lands on its end state. For a value the component also reads mid-flight (an
// indicator that another effect follows) use SpringValue { preset: Theme.springBouncy } instead, which keeps its
// velocity when the target changes and exposes value / velocity / running.
//   Rectangle { x: cur.x; SpringBehavior on x { preset: Theme.springSnappy } }
//   SpringBehavior on scale { preset: Theme.springBouncy; enabled: Theme.liquidFx }  // liquid only
import QtQuick

Behavior {
    id: root
    property var preset: Theme.springSnappy
    enabled: preset.settle > 0
    SpringAnimation {
        spring: root.preset.spring
        damping: root.preset.damping
        epsilon: 0.002
    }
}
