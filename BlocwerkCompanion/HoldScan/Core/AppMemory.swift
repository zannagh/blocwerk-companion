import Foundation
#if os(iOS)
import os
#endif

/// The memory of this app, as the system counts it against the app.
enum AppMemory {
    private static let task = task_self_trap()

    static var used: Int64 { Int64(info?.phys_footprint ?? 0) }

    /// The most since the app started.
    static var highest: Int64 { info?.ledger_phys_footprint_peak ?? 0 }

    /// What iOS lets the app use in all. Apple's computation chooses its limits by it. Nil on a Mac and where iOS does
    /// not say.
    static var allowed: Int64? {
        #if os(iOS)
        let free = Int64(os_proc_available_memory())
        return free > 0 ? free + used : nil
        #else
        return nil
        #endif
    }

    private static var info: task_vm_info_data_t? {
        var info = task_vm_info_data_t()
        var count = mach_msg_type_number_t(MemoryLayout<task_vm_info_data_t>.size / MemoryLayout<natural_t>.size)
        let answer = withUnsafeMutablePointer(to: &info) { pointer in
            pointer.withMemoryRebound(to: integer_t.self, capacity: Int(count)) {
                task_info(task, task_flavor_t(TASK_VM_INFO), $0, &count)
            }
        }
        return answer == KERN_SUCCESS ? info : nil
    }
}
